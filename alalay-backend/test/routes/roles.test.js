// The harness must be the first import (it sets the test environment).
import {
  PHOTO,
  cardholderToken,
  createAccount,
  createCard,
  createStore,
  insertTransaction,
  saleBody,
  startApi,
  storeToken,
  tokenWith,
} from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import jwt from 'jsonwebtoken';

import { User } from '../../src/models/index.js';

let api;
let store;
let storeTok;
let card;
let user;
let holderTok;
let tx;

before(async () => {
  api = await startApi();
  store = await createStore();
  storeTok = storeToken(store);
  card = await createCard();
  user = await createAccount(card, 'test-pass-123');
  holderTok = cardholderToken(user, card);
  tx = await insertTransaction({ cardholder: card, store });
});

after(() => api?.stop());

const beneficiaryRoutes = () => [
  ['GET', '/beneficiary/profile'],
  ['GET', '/beneficiary/bnpc-usage'],
  ['GET', '/beneficiary/transactions'],
  ['GET', '/beneficiary/savings-summary'],
  ['GET', '/beneficiary/establishments'],
  ['POST', '/beneficiary/devices', { fcmToken: 'test-device-token' }],
  ['GET', '/announcements'],
];

function saleForm() {
  const form = new FormData();
  form.append('data', JSON.stringify(saleBody(card)));
  form.append('image', new Blob([PHOTO], { type: 'image/jpeg' }), 'receipt.jpg');
  return form;
}

const establishmentRoutes = () => [
  ['GET', `/cards/verify/${card.idNumber}`],
  ['GET', `/cards/${card.idNumber}/bnpc-usage`],
  ['POST', '/transactions', saleForm()],
  ['GET', '/transactions'],
  ['GET', `/transactions/${tx.reference}`],
  ['GET', `/establishments/${store.id}`],
];

const receiptImage = () => ['GET', `/transactions/${tx.reference}/receipt-image`];

async function expectError(routes, token, status, code) {
  for (const [method, path, body] of routes) {
    const res = await api.call(method, path, { token, body });
    assert.equal(res.status, status, `${method} ${path}`);
    assert.equal(res.body.error.code, code, `${method} ${path}`);
  }
}

describe('sign-in is required', () => {
  const everyRoute = () => [...beneficiaryRoutes(), ...establishmentRoutes(), receiptImage()];

  it('no token: 401 AUTH_REQUIRED', async () => {
    await expectError(everyRoute(), undefined, 401, 'AUTH_REQUIRED');
  });

  it('a token the server did not sign: 401 TOKEN_INVALID', async () => {
    await expectError(everyRoute(), 'not.a.token', 401, 'TOKEN_INVALID');
  });

  it('an expired session: 401 TOKEN_EXPIRED', async () => {
    const expired = jwt.sign(
      { sub: user.id, role: 'cardholder', cardholderId: card.id, exp: Math.floor(Date.now() / 1000) - 60 },
      process.env.JWT_SECRET,
      { algorithm: 'HS256', issuer: 'alalay-api', audience: 'alalay-apps' },
    );
    await expectError(beneficiaryRoutes(), expired, 401, 'TOKEN_EXPIRED');
  });
});

describe('each app uses only its own routes', () => {
  it('a store token cannot use Beneficiary App routes: 403 FORBIDDEN', async () => {
    await expectError(beneficiaryRoutes(), storeTok, 403, 'FORBIDDEN');
  });

  it('a cardholder token cannot use Establishment App routes: 403 FORBIDDEN', async () => {
    await expectError(establishmentRoutes(), holderTok, 403, 'FORBIDDEN');
  });

  it('the cashier list, the store PIN and the card QR code are gone: 404', async () => {
    for (const [method, path, token] of [
      ['GET', `/establishments/${store.id}/cashiers`, storeTok],
      ['POST', `/establishments/${store.id}/cashiers`, storeTok],
      ['POST', `/establishments/${store.id}/verify-pin`, storeTok],
      ['PUT', `/transactions/${tx.reference}/receipt-image`, storeTok],
      ['GET', '/beneficiary/card-qr', holderTok],
    ]) {
      const res = await api.call(method, path, { token });
      assert.equal(res.status, 404, `${method} ${path}`);
    }
  });

  it('a store cannot open another store: 403 FORBIDDEN', async () => {
    const other = await createStore();
    const res = await api.call('GET', `/establishments/${other.id}`, { token: storeTok });
    assert.equal(res.status, 403);
  });

  it('the right role gets in', async () => {
    for (const [method, path, body] of beneficiaryRoutes()) {
      const res = await api.call(method, path, { token: holderTok, body });
      assert.ok([200, 204].includes(res.status), `${method} ${path}: ${res.status}`);
    }
    for (const [method, path, body] of establishmentRoutes()) {
      const res = await api.call(method, path, { token: storeTok, body });
      assert.ok([200, 201].includes(res.status), `${method} ${path}: ${res.status}`);
    }
  });

  it('receipt photos: only that store and that cardholder', async () => {
    const [method, path] = receiptImage();
    // Allowed, but this older transaction has no photo.
    for (const token of [storeTok, holderTok]) {
      const res = await api.call(method, path, { token });
      assert.equal(res.status, 404);
      assert.equal(res.body.error.code, 'IMAGE_NOT_FOUND');
    }
    const otherStore = await createStore();
    const otherCard = await createCard();
    const otherHolder = cardholderToken(await createAccount(otherCard), otherCard);
    for (const token of [storeToken(otherStore), otherHolder]) {
      const res = await api.call(method, path, { token });
      assert.equal(res.status, 404);
      assert.equal(res.body.error.code, 'TRANSACTION_NOT_FOUND');
    }
  });
});

describe('companion role removed', () => {
  it('the User model accepts only role "cardholder"', async () => {
    const other = await createCard();
    await assert.rejects(
      User.create({
        cardholderId: other._id,
        role: 'companion',
        passwordHash: 'not-a-real-hash',
        consentAt: new Date(),
      }),
      (err) => err.name === 'ValidationError' && 'role' in err.errors,
    );
  });

  it('a token with role "companion" is refused where it used to be read-only: 403', async () => {
    const companion = tokenWith({ sub: user.id, role: 'companion', cardholderId: card.id });
    await expectError([...beneficiaryRoutes(), receiptImage()], companion, 403, 'FORBIDDEN');
  });

  it('sign-in and the profile report role "cardholder"', async () => {
    const login = await api.call('POST', '/auth/beneficiary/login', {
      body: { idNumber: card.idNumber, password: 'test-pass-123' },
    });
    assert.equal(login.status, 200);
    assert.equal(login.body.user.role, 'cardholder');
    const profile = await api.call('GET', '/beneficiary/profile', { token: login.body.token });
    assert.equal(profile.body.role, 'cardholder');
  });
});
