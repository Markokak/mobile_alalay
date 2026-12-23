// The harness must be the first import (it sets the test environment).
import {
  DAY_MS,
  TEST_PIN,
  cardholderToken,
  createAccount,
  createCard,
  createStore,
  insertTransaction,
  startApi,
} from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { User } from '../../src/models/index.js';

const MINUTE_MS = 60 * 1000;
const WRONG_PIN = '000001';

let api;

before(async () => {
  api = await startApi();
});

after(() => api?.stop());

/** A new account and the token of its phone. */
async function signedIn(overrides) {
  const card = await createCard();
  const user = await createAccount(card, overrides);
  return { card, user, token: cardholderToken(user, card) };
}

const enter = (token, pin = TEST_PIN) =>
  api.call('POST', '/beneficiary/pin', { token, body: { pin } });
const profile = (token) => api.call('GET', '/beneficiary/profile', { token });
const daysAgo = (days, plusMs = 0) => new Date(Date.now() - days * DAY_MS + plusMs);

describe('the PIN is asked once every 7 days', () => {
  it('not before 7 days', async () => {
    const { token } = await signedIn({ pinVerifiedAt: daysAgo(7, MINUTE_MS) });
    assert.equal((await profile(token)).status, 200);
  });

  it('from 7 days on: 403 PIN_REQUIRED everywhere, until the right PIN is entered', async () => {
    const { card, token } = await signedIn({ pinVerifiedAt: daysAgo(7) });
    const tx = await insertTransaction({ cardholder: card, store: await createStore() });
    const pages = [
      '/beneficiary/profile',
      '/beneficiary/bnpc-usage',
      '/beneficiary/transactions',
      '/beneficiary/savings-summary',
      '/beneficiary/establishments',
      '/announcements',
      `/transactions/${tx.reference}/receipt-image`,
    ];
    for (const path of pages) {
      const res = await api.call('GET', path, { token });
      assert.equal(res.status, 403, path);
      assert.equal(res.body.error.code, 'PIN_REQUIRED', path);
    }

    assert.equal((await enter(token)).status, 204);
    for (const path of pages) {
      const again = await api.call('GET', path, { token });
      assert.notEqual(again.status, 403, path);
    }
  });
});

describe('wrong PINs', () => {
  it('5 in a row lock the PIN for 15 minutes, also for the right PIN', async () => {
    const { user, token } = await signedIn({ pinVerifiedAt: daysAgo(8) });
    for (const left of [4, 3, 2, 1]) {
      const res = await enter(token, WRONG_PIN);
      assert.equal(res.status, 401);
      assert.equal(res.body.error.code, 'PIN_INVALID');
      assert.deepEqual(res.body.error.details, { attemptsRemaining: left });
    }
    for (const pin of [WRONG_PIN, TEST_PIN]) {
      const res = await enter(token, pin);
      assert.equal(res.status, 423);
      assert.equal(res.body.error.code, 'PIN_LOCKED');
      const { lockedUntil, retryAfterSeconds } = res.body.error.details;
      assert.ok(retryAfterSeconds > 890 && retryAfterSeconds <= 900);
      assert.equal(res.headers.get('retry-after'), String(retryAfterSeconds));
      assert.ok(Date.parse(lockedUntil) > Date.now());
    }
    assert.equal((await profile(token)).body.error.code, 'PIN_REQUIRED');

    // After the wait: a new set of tries, and the right PIN opens the app.
    await User.updateOne({ _id: user._id }, { $set: { pinLockedUntil: new Date() } });
    assert.equal((await enter(token, WRONG_PIN)).body.error.details.attemptsRemaining, 4);
    assert.equal((await enter(token)).status, 204);
    assert.equal((await profile(token)).status, 200);
  });

  it('the right PIN starts the count again', async () => {
    const { token } = await signedIn({ pinVerifiedAt: daysAgo(8) });
    await enter(token, WRONG_PIN);
    await enter(token, WRONG_PIN);
    await enter(token);
    assert.equal((await enter(token, WRONG_PIN)).body.error.details.attemptsRemaining, 4);
  });

  it('many tries at the same moment do not get past the limit', async () => {
    const { user, token } = await signedIn({ pinVerifiedAt: daysAgo(8) });
    const all = await Promise.all(Array.from({ length: 20 }, () => enter(token, WRONG_PIN)));
    const wrong = all.filter((r) => r.body.error.code === 'PIN_INVALID');
    const locked = all.filter((r) => r.body.error.code === 'PIN_LOCKED');
    assert.equal(wrong.length, 4);
    assert.equal(locked.length, 16);
    const account = await User.findById(user._id);
    assert.ok(account.pinLockedUntil > new Date());
  });

  it('a right PIN that arrives right after the fifth wrong one is not accepted', async () => {
    // Five tries are counted, but the lock is not written yet.
    const { token } = await signedIn({ pinVerifiedAt: daysAgo(8), failedPinAttempts: 5 });
    const res = await enter(token);
    assert.equal(res.status, 423);
    assert.equal((await enter(token)).body.error.code, 'PIN_LOCKED');
  });

  it('something that is not a 6-digit PIN is refused and not counted', async () => {
    const { user, token } = await signedIn({ pinVerifiedAt: daysAgo(8) });
    for (const pin of ['', '12345', '1234567', 'abcdef']) {
      assert.equal((await enter(token, pin)).status, 400, pin);
    }
    assert.equal((await User.findById(user._id)).failedPinAttempts, 0);
  });
});

describe('accounts that cannot be used', () => {
  it('deactivated by the office: 401 ACCOUNT_DEACTIVATED, also for the PIN', async () => {
    const { user, token } = await signedIn();
    assert.equal((await profile(token)).status, 200);
    await User.updateOne({ _id: user._id }, { $set: { status: 'disabled' } });
    for (const res of [await profile(token), await enter(token)]) {
      assert.equal(res.status, 401);
      assert.equal(res.body.error.code, 'ACCOUNT_DEACTIVATED');
    }
  });

  it('an account that no longer exists: 401 TOKEN_INVALID', async () => {
    const { user, token } = await signedIn();
    await User.deleteOne({ _id: user._id });
    for (const res of [await profile(token), await enter(token)]) {
      assert.equal(res.status, 401);
      assert.equal(res.body.error.code, 'TOKEN_INVALID');
    }
  });

  it('the phone that was signed out cannot enter the PIN', async () => {
    const { card, user, token } = await signedIn({ pinVerifiedAt: daysAgo(8) });
    await User.updateOne({ _id: user._id }, { $set: { sessionId: 'the-new-phone' } });
    const res = await enter(token);
    assert.equal(res.status, 401);
    assert.equal(res.body.error.code, 'SIGNED_OUT_OTHER_PHONE');
    assert.equal(card.status, 'active');
  });
});
