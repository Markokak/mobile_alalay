// The harness must be the first import (it sets the test environment).
import {
  cardholderToken,
  createAccount,
  createCard,
  createStore,
  insertTransaction,
  manila,
  manilaDateOnly,
  saleBody,
  startApi,
  storeToken,
} from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, describe, it } from 'node:test';

import { Cardholder, Transaction } from '../../src/models/index.js';
import { isUnusualFrequency } from '../../src/services/unusualFrequency.js';
import { businessDayRange, businessWeekRange } from '../../src/utils/week.js';

let api;
let store;
let token;

before(async () => {
  api = await startApi();
  store = await createStore();
  token = storeToken(store);
});

after(() => api?.stop());

const save = (body, as = token) => api.call('POST', '/transactions', { token: as, body });
const hasFlag = (res, flag) => res.body.transaction.flags.includes(flag);

describe('unusual frequency flag (SAMPLE rule: more than 3 in one Manila day)', () => {
  it('the 4th and 5th transactions of the day are saved with the flag', async () => {
    const card = await createCard();
    const flagged = [];
    for (let i = 0; i < 5; i += 1) {
      const res = await save(saleBody(card));
      assert.equal(res.status, 201);
      flagged.push(hasFlag(res, 'unusualFrequency'));
    }
    assert.deepEqual(flagged, [false, false, false, true, true]);
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 5);
  });

  it('counts the transactions of every store', async () => {
    const card = await createCard();
    const otherStore = await createStore({ businessType: 'grocery' });
    await insertTransaction({ cardholder: card, store: otherStore });
    await insertTransaction({ cardholder: card, store: otherStore });
    await insertTransaction({ cardholder: card, store });
    const res = await save(saleBody(card));
    assert.equal(res.status, 201);
    assert.ok(hasFlag(res, 'unusualFrequency'));
  });

  it('yesterday (Manila) does not count toward today', async () => {
    const card = await createCard();
    const { start } = businessDayRange(new Date());
    for (let minutes = 1; minutes <= 3; minutes += 1) {
      // 23:57, 23:58 and 23:59 yesterday, Manila time.
      await insertTransaction({ cardholder: card, store, createdAt: new Date(start - minutes * 60_000) });
    }
    const res = await save(saleBody(card));
    assert.equal(res.status, 201);
    assert.equal(hasFlag(res, 'unusualFrequency'), false);
  });

  it('the limit and the period come from config (day, week, month)', async () => {
    const card = await createCard();
    const now = manila(2026, 12, 23, 12); // Wednesday
    await insertTransaction({ cardholder: card, store, createdAt: manila(2026, 12, 21, 9) }); // Monday, same week
    await insertTransaction({ cardholder: card, store, createdAt: manila(2026, 12, 2, 9) }); // same month
    const check = (maxTransactions, period) =>
      isUnusualFrequency(card._id, now, { maxTransactions, period });
    assert.equal(await check(1, 'day'), false); // 0 today + this one = 1
    assert.equal(await check(1, 'week'), true); // 1 this week + this one = 2 > 1
    assert.equal(await check(2, 'week'), false);
    assert.equal(await check(2, 'month'), true); // 2 this month + this one = 3 > 2
    assert.equal(await check(3, 'month'), false);
  });

  it('the cardholder never sees flags', async () => {
    const card = await createCard();
    const user = await createAccount(card);
    for (let i = 0; i < 4; i += 1) await save(saleBody(card));
    const res = await api.call('GET', '/beneficiary/transactions', {
      token: cardholderToken(user, card),
    });
    assert.equal(res.body.items.length, 4);
    for (const item of res.body.items) {
      assert.equal('flags' in item, false);
      assert.equal('cashierName' in item, false);
    }
  });
});

describe('weekly BNPC limit flag (PHP 125, Monday 00:00 to Monday 00:00 Manila)', () => {
  const five = (total, discount) =>
    ({ discountType: 'five', totalCentavos: total, discountCentavos: discount });

  it('a 5% sale that goes past PHP 125 is saved with overBnpcWeeklyCap', async () => {
    const card = await createCard();
    await insertTransaction({ cardholder: card, store, ...five(200_000, 10_000) });

    const atCap = await save(saleBody(card, five(50_000, 2_500))); // 10,000 + 2,500 = 12,500
    assert.equal(atCap.status, 201);
    assert.equal(hasFlag(atCap, 'overBnpcWeeklyCap'), false);

    const over = await save(saleBody(card, five(2_000, 100))); // 12,600
    assert.equal(over.status, 201);
    assert.ok(hasFlag(over, 'overBnpcWeeklyCap'));
    assert.equal(over.body.bnpcWeek.usedCentavos, 12_600);
    assert.equal(over.body.bnpcWeek.capCentavos, 12_500);
    assert.equal(over.body.bnpcWeek.remainingCentavos, 0);
  });

  it('last week does not count', async () => {
    const card = await createCard();
    const { weekStart } = businessWeekRange(new Date());
    await insertTransaction({
      cardholder: card,
      store,
      ...five(250_000, 12_500),
      createdAt: new Date(weekStart - 60_000), // Sunday 23:59 Manila
    });
    const res = await save(saleBody(card, five(20_000, 1_000)));
    assert.equal(hasFlag(res, 'overBnpcWeeklyCap'), false);
    assert.equal(res.body.bnpcWeek.usedCentavos, 1_000);
  });

  it('20% and mixed receipts do not count, and mixed still goes to review', async () => {
    const card = await createCard();
    await insertTransaction({
      cardholder: card,
      store,
      discountType: 'mixed',
      totalCentavos: 300_000,
      discountCentavos: 50_000,
    });
    const fiveRes = await save(saleBody(card, five(20_000, 1_000)));
    assert.equal(hasFlag(fiveRes, 'overBnpcWeeklyCap'), false);
    assert.equal(fiveRes.body.bnpcWeek.usedCentavos, 1_000);

    const mixed = await save(
      saleBody(card, { discountType: 'mixed', totalCentavos: 300_000, discountCentavos: 50_000 }),
    );
    assert.equal(mixed.status, 201);
    assert.equal(mixed.body.transaction.receiptStatus, 'needsReview');
    assert.equal(hasFlag(mixed, 'overBnpcWeeklyCap'), false);
    assert.equal(mixed.body.bnpcWeek.usedCentavos, 1_000);
  });
});

describe('no double saving: clientRequestId', () => {
  it('the same clientRequestId twice gives one transaction; the repeat gets it back with 200', async () => {
    const card = await createCard();
    const clientRequestId = randomUUID();
    const first = await save(saleBody(card, { clientRequestId }));
    const again = await save(saleBody(card, { clientRequestId }));
    assert.equal(first.status, 201);
    assert.equal(again.status, 200);
    assert.equal(again.headers.get('idempotent-replayed'), 'true');
    assert.equal(first.headers.get('idempotent-replayed'), null);
    assert.equal(again.body.transaction.reference, first.body.transaction.reference);
    assert.equal(again.body.transaction.cardholderName, first.body.transaction.cardholderName);
    assert.equal(again.body.bnpcWeek.capCentavos, 12_500);
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 1);
  });

  it('upper and lower case of one UUID are the same request', async () => {
    const card = await createCard();
    const clientRequestId = randomUUID();
    const first = await save(saleBody(card, { clientRequestId: clientRequestId.toUpperCase() }));
    const again = await save(saleBody(card, { clientRequestId }));
    assert.equal(first.status, 201);
    assert.equal(again.status, 200);
    assert.equal(again.body.transaction.reference, first.body.transaction.reference);
  });

  it('five copies sent at the same time still save once', async () => {
    const card = await createCard();
    const clientRequestId = randomUUID();
    const results = await Promise.all(
      Array.from({ length: 5 }, () => save(saleBody(card, { clientRequestId }))),
    );
    assert.deepEqual(results.map((r) => r.status).sort(), [200, 200, 200, 200, 201]);
    assert.equal(new Set(results.map((r) => r.body.transaction.reference)).size, 1);
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 1);
  });

  it('another store can use the same UUID: separate transactions', async () => {
    const card = await createCard();
    const otherStore = await createStore();
    const clientRequestId = randomUUID();
    const a = await save(saleBody(card, { clientRequestId }));
    const b = await save(saleBody(card, { clientRequestId }), storeToken(otherStore));
    assert.equal(a.status, 201);
    assert.equal(b.status, 201);
    assert.notEqual(a.body.transaction.reference, b.body.transaction.reference);
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 2);
  });

  it('without clientRequestId every request saves (current cashier app)', async () => {
    const card = await createCard();
    const a = await save(saleBody(card));
    const b = await save(saleBody(card));
    assert.equal(a.status, 201);
    assert.equal(b.status, 201);
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 2);
  });

  it('a retry after the card expired still gets the saved transaction; a new save is refused', async () => {
    const card = await createCard();
    const clientRequestId = randomUUID();
    const first = await save(saleBody(card, { clientRequestId }));
    await Cardholder.updateOne({ _id: card._id }, { $set: { expiryDate: manilaDateOnly(-1) } });

    const retry = await save(saleBody(card, { clientRequestId }));
    assert.equal(retry.status, 200);
    assert.equal(retry.body.transaction.reference, first.body.transaction.reference);

    const fresh = await save(saleBody(card, { clientRequestId: randomUUID() }));
    assert.equal(fresh.status, 422);
    assert.equal(fresh.body.error.code, 'CARD_EXPIRED');
  });

  it('a value that is not a UUID is a 400 VALIDATION_ERROR', async () => {
    const card = await createCard();
    const res = await save(saleBody(card, { clientRequestId: 'retry-1' }));
    assert.equal(res.status, 400);
    assert.equal(res.body.error.code, 'VALIDATION_ERROR');
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 0);
  });

  it('a unique index enforces it and skips transactions without the field', async () => {
    const indexes = await Transaction.listIndexes();
    const index = indexes.find((i) => i.key.clientRequestId === 1);
    assert.ok(index, 'index on { establishmentId, clientRequestId }');
    assert.deepEqual(index.key, { establishmentId: 1, clientRequestId: 1 });
    assert.equal(index.unique, true);
    assert.deepEqual(index.partialFilterExpression, { clientRequestId: { $type: 'string' } });
  });
});
