// The harness must be the first import (it sets the test environment).
import {
  TEST_PIN,
  cardholderToken,
  createAccount,
  createCard,
  startApi,
} from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { Cardholder, User } from '../../src/models/index.js';
import { hashSecret, verifySecret } from '../../src/services/passwords.js';

let api;

before(async () => {
  api = await startApi();
});

after(() => api?.stop());

const check = (idNumber) => api.call('POST', '/auth/activation/check', { body: { idNumber } });
const activate = (idNumber, overrides = {}) =>
  api.call('POST', '/auth/activation', {
    body: { idNumber, consent: true, pin: TEST_PIN, ...overrides },
  });
const profile = (token) => api.call('GET', '/beneficiary/profile', { token });
const accountOf = (card) =>
  User.findOne({ cardholderId: card._id }).select('+pinHash +sessionId +passwordHash').lean();

/** Cards and accounts that cannot activate, with the error each one gets. */
async function refused() {
  const deactivated = await createCard();
  await createAccount(deactivated, { status: 'disabled' });
  return [
    [await createCard({ status: 'inactive' }), 422, 'CARD_INACTIVE'],
    [await createCard({ status: 'revoked' }), 422, 'CARD_REVOKED'],
    [deactivated, 403, 'ACCOUNT_DEACTIVATED'],
    [{ idNumber: 'SC-NONE-0000-0000' }, 422, 'CARD_NOT_REGISTERED'],
    [{ idNumber: 'not an ID number' }, 422, 'CARD_NOT_REGISTERED'],
  ];
}

describe('activation, first step: the scanned card', () => {
  it('a registered, active card: 204 with nothing about the person', async () => {
    const card = await createCard();
    const res = await check(card.idNumber.toLowerCase());
    assert.equal(res.status, 204);
    assert.equal(res.body, null);
    assert.equal(await accountOf(card), null, 'nothing is saved before consent');
  });

  it('other cards are refused in both steps, without personal information', async () => {
    for (const [card, status, code] of await refused()) {
      const before = card._id && (await accountOf(card));
      for (const res of [await check(card.idNumber), await activate(card.idNumber)]) {
        assert.equal(res.status, status, code);
        assert.equal(res.body.error.code, code);
        assert.deepEqual(Object.keys(res.body.error), ['code', 'message']);
        const text = JSON.stringify(res.body);
        for (const secret of [card.idNumber, card.displayName, card.barangay]) {
          assert.ok(!secret || !text.includes(secret), code);
        }
      }
      if (card._id) assert.deepEqual(await accountOf(card), before, `${code}: account unchanged`);
    }
  });
});

describe('activation, second step: consent and PIN', () => {
  it('needs the consent and a 6-digit PIN; otherwise nothing is sent or saved', async () => {
    const card = await createCard();
    for (const wrong of [
      { consent: undefined },
      { consent: false },
      { pin: undefined },
      { pin: '12345' },
      { pin: '1234567' },
      { pin: '12a456' },
    ]) {
      const res = await activate(card.idNumber, wrong);
      assert.equal(res.status, 400, JSON.stringify(wrong));
      assert.equal(res.body.error.code, 'VALIDATION_ERROR');
      assert.equal(res.body.cardholder, undefined);
    }
    assert.equal(await accountOf(card), null);
  });

  it('records the consent, keeps only a hash of the PIN and signs in the phone', async () => {
    const card = await createCard();
    const from = Date.now();
    const res = await activate(card.idNumber);
    assert.equal(res.status, 201);
    assert.deepEqual(Object.keys(res.body).sort(), [
      'cardholder',
      'expiresAt',
      'token',
      'tokenType',
    ]);
    assert.equal(res.body.tokenType, 'Bearer');
    assert.equal(res.body.expiresAt, null, 'the cardholder stays signed in');
    assert.equal(res.body.cardholder.idNumberMasked, card.idNumber.replace(/-TEST-\d{4}-0001$/, '-****-****-*001'));
    assert.ok(res.body.cardholder.claimedAt);
    assert.ok(!JSON.stringify(res.body).includes(card.idNumber));

    const account = await accountOf(card);
    assert.ok(account.consentAt.getTime() >= from);
    assert.ok(account.pinVerifiedAt.getTime() >= from, 'the 7 days start now');
    assert.equal(account.status, 'active');
    assert.notEqual(account.pinHash, TEST_PIN);
    assert.ok(await verifySecret(TEST_PIN, account.pinHash));
    const linked = await Cardholder.findById(card._id).lean();
    assert.equal(String(linked.userId), String(account._id));

    const me = await profile(res.body.token);
    assert.equal(me.status, 200);
    assert.equal(me.body.cardholder.displayName, card.displayName);
  });

  it('an account from the earlier password login can activate', async () => {
    const card = await createCard();
    const passwordHash = await hashSecret('an-old-password');
    const old = await createAccount(card, {
      passwordHash,
      pinHash: undefined,
      pinVerifiedAt: undefined,
      sessionId: undefined,
    });
    const res = await activate(card.idNumber);
    assert.equal(res.status, 201);
    const account = await accountOf(card);
    assert.equal(String(account._id), old.id, 'the same account');
    assert.equal(account.passwordHash, passwordHash, 'the stored field is left alone');
    // The token from the password login does not carry a phone.
    const before = await profile(cardholderToken(old, card));
    assert.equal(before.status, 401);
    assert.equal(before.body.error.code, 'TOKEN_INVALID');
  });
});

describe('one phone per account', () => {
  it('activating on another phone signs out the first and sets the new PIN', async () => {
    const card = await createCard();
    const first = (await activate(card.idNumber)).body;
    await User.updateOne({ cardholderId: card._id }, { $set: { fcmTokens: ['first-phone'] } });
    const second = (await activate(card.idNumber, { pin: '730164' })).body;

    const old = await profile(first.token);
    assert.equal(old.status, 401);
    assert.equal(old.body.error.code, 'SIGNED_OUT_OTHER_PHONE');
    assert.equal((await profile(second.token)).status, 200);

    assert.equal(await User.countDocuments({ cardholderId: card._id }), 1);
    const account = await accountOf(card);
    assert.deepEqual(account.fcmTokens, [], 'the first phone gets no more notifications');
    assert.ok(await verifySecret('730164', account.pinHash));
    assert.ok(!(await verifySecret(TEST_PIN, account.pinHash)));
  });

  it('two phones at the same moment: one account, one phone signed in', async () => {
    const card = await createCard();
    const both = await Promise.all([activate(card.idNumber), activate(card.idNumber)]);
    assert.deepEqual(both.map((r) => r.status), [201, 201]);
    assert.equal(await User.countDocuments({ cardholderId: card._id }), 1);
    const open = await Promise.all(both.map((r) => profile(r.body.token)));
    assert.deepEqual(open.map((r) => r.status).sort(), [200, 401]);
  });
});
