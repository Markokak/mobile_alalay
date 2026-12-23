// The harness must be the first import (it sets the test environment).
import { TEST_PIN, startApi } from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { execFile } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';
import { after, before, describe, it } from 'node:test';

import { Cardholder, Transaction } from '../../src/models/index.js';
import { isCardExpired } from '../../src/services/cardValidity.js';
import { openReceiptImage } from '../../src/services/receiptImages.js';

const run = promisify(execFile);
const backendRoot = fileURLToPath(new URL('../..', import.meta.url));

let api;

before(async () => {
  api = await startApi();
});

after(() => api?.stop());

/** Runs `npm run seed`'s script against the in-memory database only. */
function seed() {
  assert.ok(api.uri.startsWith('mongodb://127.0.0.1:'));
  return run(process.execPath, ['scripts/seed.js'], {
    cwd: backendRoot,
    env: { ...process.env, MONGODB_URI: api.uri },
    timeout: 60_000,
  });
}

describe('seed script (sample cards with and without expiry)', () => {
  it('creates active, expired, revoked and no-expiry cards, and a second run adds nothing', async () => {
    const first = await seed();
    assert.match(first.stdout, /Seed done: \d+ created, 0 already present/);

    const cards = await Cardholder.find().lean();
    assert.equal(cards.length, 13);
    assert.equal(cards.filter((c) => c.status === 'revoked').length, 1);
    const now = new Date();
    const active = cards.filter((c) => c.status === 'active');
    const expired = active.filter((c) => isCardExpired(c.expiryDate, now)).map((c) => c.idNumber);
    const withFutureExpiry = active.filter((c) => c.expiryDate && !isCardExpired(c.expiryDate, now));
    const withoutExpiry = active.filter((c) => !c.expiryDate);

    assert.deepEqual(expired.sort(), ['PWD-DEMO-5540-2201', 'SC-DEMO-8850-1029']);
    assert.equal(withFutureExpiry.length, 5);
    assert.equal(withoutExpiry.length, 3);
    assert.ok(withoutExpiry.some((c) => c.cardType === 'pwd'), 'a PWD card without expiry');
    assert.equal(await Transaction.countDocuments(), 15);

    const second = await seed();
    assert.match(second.stdout, /Seed done: 0 created/);
    assert.equal(await Cardholder.countDocuments(), 13);
  });

  it('every sample transaction has a photo; one of each review reason; amounts empty when unread', async () => {
    const all = await Transaction.find().lean();
    for (const tx of all) {
      assert.equal(tx.receiptImageUrl, `/v1/transactions/${tx.reference}/receipt-image`);
      const image = await openReceiptImage(tx.reference);
      assert.equal(image.contentType, 'image/png');
      image.stream.destroy();
    }
    const review = all.filter((tx) => tx.receiptStatus === 'needsReview');
    assert.deepEqual(review.flatMap((tx) => tx.reviewReasons).sort(), ['mixed', 'unclear', 'wrongValues']);
    const unclear = review.find((tx) => tx.reviewReasons.includes('unclear'));
    assert.equal(unclear.totalCentavos, null);
    assert.equal(unclear.discountCentavos, null);
    assert.equal(unclear.discountType, null);
  });

  it('the card check agrees: expired, valid with an expiry date, valid without one', async () => {
    const login = await api.call('POST', '/auth/login', {
      body: { username: 'botika.demo', password: 'test-seed-password' },
    });
    assert.equal(login.status, 200);
    const token = login.body.token;
    const verify = (id) => api.call('GET', `/cards/verify/${id}`, { token });

    const expired = await verify('SC-DEMO-8850-1029');
    assert.equal(expired.body.result, 'invalid');
    assert.equal(expired.body.reason, 'expired');

    const dated = await verify('SC-DEMO-0187-2041');
    assert.equal(dated.body.result, 'valid');
    assert.match(dated.body.cardholder.expiryDate, /^\d{4}-\d{2}-\d{2}$/);

    const lifetime = await verify('PWD-DEMO-2210-5566');
    assert.equal(lifetime.body.result, 'valid');
    assert.equal(lifetime.body.cardholder.expiryDate, null);
  });

  it('the expired sample cardholder can activate and still sees their history', async () => {
    const activated = await api.call('POST', '/auth/activation', {
      body: { idNumber: 'SC-DEMO-8850-1029', consent: true, pin: TEST_PIN },
    });
    assert.equal(activated.status, 201);
    assert.equal(activated.body.cardholder.expired, true);
    const history = await api.call('GET', '/beneficiary/transactions', {
      token: activated.body.token,
    });
    assert.equal(history.body.total, 1);
  });

  it('inactive, revoked and unknown sample cards cannot activate', async () => {
    for (const [idNumber, code] of [
      ['SC-DEMO-3310-7781', 'CARD_INACTIVE'],
      ['SC-DEMO-9960-5512', 'CARD_REVOKED'],
      ['SC-DEMO-0000-0000', 'CARD_NOT_REGISTERED'],
    ]) {
      const res = await api.call('POST', '/auth/activation/check', { body: { idNumber } });
      assert.equal(res.body.error.code, code);
    }
  });
});
