// The harness must be the first import (it sets the test environment).
import {
  DAY_MS,
  cardholderToken,
  createAccount,
  createCard,
  createStore,
  insertTransaction,
  manilaDateOnly,
  manilaDay,
  saleBody,
  startApi,
  storeToken,
} from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { Cardholder, Transaction } from '../../src/models/index.js';

let api;
let store;
let token;

before(async () => {
  api = await startApi();
  store = await createStore();
  token = storeToken(store);
});

after(() => api?.stop());

describe('expiryDate on cardholders', () => {
  it('is stored as the Manila date at UTC midnight', async () => {
    const card = await createCard({ expiryDate: new Date('2027-03-30T16:00:00Z') }); // 31 Mar 00:00 Manila
    const stored = await Cardholder.findById(card._id).lean();
    assert.equal(stored.expiryDate.toISOString(), '2027-03-31T00:00:00.000Z');
  });

  it('is optional', async () => {
    const card = await createCard({ cardType: 'pwd' });
    const stored = await Cardholder.findById(card._id).lean();
    assert.equal(stored.expiryDate, undefined);
  });
});

describe('card check: GET /cards/verify/:idNumber', () => {
  it('a card that expired yesterday is invalid with reason "expired"', async () => {
    const card = await createCard({ expiryDate: manilaDateOnly(-1) });
    const res = await api.call('GET', `/cards/verify/${card.idNumber}`, { token });
    assert.equal(res.status, 200);
    assert.equal(res.body.result, 'invalid');
    assert.equal(res.body.reason, 'expired');
    assert.equal(res.body.expiryDate, manilaDay(-1));
    assert.equal(res.body.maskedId, `SC-****-****-*001`);
    assert.equal(res.body.cardholder, undefined);
  });

  it('a card is still valid on its expiry date', async () => {
    const card = await createCard({ expiryDate: manilaDateOnly(0) });
    const res = await api.call('GET', `/cards/verify/${card.idNumber}`, { token });
    assert.equal(res.body.result, 'valid');
    assert.equal(res.body.cardholder.expiryDate, manilaDay(0));
  });

  it('a card without an expiry date is valid, with expiryDate null', async () => {
    const card = await createCard({ cardType: 'pwd' });
    const res = await api.call('GET', `/cards/verify/${card.idNumber}`, { token });
    assert.equal(res.body.result, 'valid');
    assert.equal(res.body.cardholder.expiryDate, null);
  });

  it('an inactive or revoked card that is also expired reports its status', async () => {
    for (const status of ['inactive', 'revoked']) {
      const card = await createCard({ status, expiryDate: manilaDateOnly(-10) });
      const res = await api.call('GET', `/cards/verify/${card.idNumber}`, { token });
      assert.equal(res.body.result, 'invalid');
      assert.equal(res.body.reason, status);
      assert.equal(res.body.cardholder, undefined);
    }
  });
});

describe('saving and the BNPC lookup refuse expired cards', () => {
  it('POST /transactions answers 422 CARD_EXPIRED and saves nothing', async () => {
    const card = await createCard({ expiryDate: manilaDateOnly(-1) });
    const res = await api.save(token, saleBody(card));
    assert.equal(res.status, 422);
    assert.equal(res.body.error.code, 'CARD_EXPIRED');
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 0);
  });

  it('POST /transactions still saves on the expiry date itself', async () => {
    const card = await createCard({ expiryDate: manilaDateOnly(0) });
    const res = await api.save(token, saleBody(card));
    assert.equal(res.status, 201);
  });

  it('an inactive, revoked or unknown card answers 422 CARD_NOT_VALID', async () => {
    for (const card of [
      await createCard({ status: 'inactive' }),
      await createCard({ status: 'revoked' }),
      { idNumber: 'SC-NONE-0000-0000' },
    ]) {
      const res = await api.save(token, saleBody(card));
      assert.equal(res.status, 422);
      assert.equal(res.body.error.code, 'CARD_NOT_VALID');
    }
  });

  it('GET /cards/:idNumber/bnpc-usage answers 422 CARD_EXPIRED; valid cards still answer', async () => {
    const expired = await createCard({ expiryDate: manilaDateOnly(-1) });
    const res = await api.call('GET', `/cards/${expired.idNumber}/bnpc-usage`, { token });
    assert.equal(res.status, 422);
    assert.equal(res.body.error.code, 'CARD_EXPIRED');

    const valid = await createCard({ expiryDate: manilaDateOnly(30) });
    const ok = await api.call('GET', `/cards/${valid.idNumber}/bnpc-usage`, { token });
    assert.equal(ok.status, 200);
    assert.equal(ok.body.capCentavos, 12_500);
  });
});

describe('an expired cardholder can still sign in and see their history', () => {
  it('login works; profile shows expiryDate and expired: true; history and savings load', async () => {
    const card = await createCard({ expiryDate: manilaDateOnly(-5) });
    await createAccount(card, 'test-pass-123');
    const old = await insertTransaction({
      cardholder: card,
      store,
      createdAt: new Date(Date.now() - 20 * DAY_MS), // before the card expired
    });

    const login = await api.call('POST', '/auth/beneficiary/login', {
      body: { idNumber: card.idNumber, password: 'test-pass-123' },
    });
    assert.equal(login.status, 200);
    assert.equal(login.body.cardholder.expiryDate, manilaDay(-5));
    assert.equal(login.body.cardholder.expired, true);

    const session = login.body.token;
    const profile = await api.call('GET', '/beneficiary/profile', { token: session });
    assert.equal(profile.status, 200);
    assert.equal(profile.body.cardholder.expiryDate, manilaDay(-5));
    assert.equal(profile.body.cardholder.expired, true);

    const history = await api.call('GET', '/beneficiary/transactions', { token: session });
    assert.equal(history.status, 200);
    assert.deepEqual(
      history.body.items.map((t) => t.reference),
      [old.reference],
    );

    const savings = await api.call('GET', '/beneficiary/savings-summary', { token: session });
    assert.equal(savings.status, 200);
    assert.equal(savings.body.transactionCount, 1);
  });

  it('an expired card can still be activated (claim)', async () => {
    const card = await createCard({ expiryDate: manilaDateOnly(-5) });
    const res = await api.call('POST', '/auth/claim', {
      body: { idNumber: card.idNumber, birthdate: '1950-01-01', password: 'test-pass-123', consent: true },
    });
    assert.equal(res.status, 201);
    assert.equal(res.body.cardholder.expired, true);
  });

  it('profile of a card that expires later or never: expired false', async () => {
    const later = await createCard({ expiryDate: manilaDateOnly(400) });
    const laterUser = await createAccount(later);
    const a = await api.call('GET', '/beneficiary/profile', { token: cardholderToken(laterUser, later) });
    assert.equal(a.body.cardholder.expiryDate, manilaDay(400));
    assert.equal(a.body.cardholder.expired, false);

    const never = await createCard({ cardType: 'pwd' });
    const neverUser = await createAccount(never);
    const b = await api.call('GET', '/beneficiary/profile', { token: cardholderToken(neverUser, never) });
    assert.equal(b.body.cardholder.expiryDate, null);
    assert.equal(b.body.cardholder.expired, false);
  });
});
