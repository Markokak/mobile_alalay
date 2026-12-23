// The harness must be the first import (it sets the test environment).
import {
  cardholderToken,
  createAccount,
  createCard,
  createStore,
  insertTransaction,
  manila,
  startApi,
} from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { after, before, describe, it } from 'node:test';

import { Transaction } from '../../src/models/index.js';

let api;
let token; // the cardholder under test
let emptyToken; // a cardholder with no transactions
const stores = {};
const tx = {};

before(async () => {
  api = await startApi();

  stores.botikaUno = await createStore({ name: 'SAMPLE Botika Uno', branch: 'Batasan', businessType: 'pharmacy' });
  stores.botikaDos = await createStore({ name: 'botika dos', branch: 'Commonwealth', businessType: 'pharmacy' });
  stores.grocer = await createStore({ name: 'Grocer Kamuning', branch: 'Kamuning', businessType: 'grocery' });
  stores.cafe = await createStore({ name: 'Cafe (Test) Kitchen', branch: 'Diliman', businessType: 'restaurant' });
  stores.other = await createStore({ name: 'Other Shop', branch: 'Cubao', businessType: 'other' });
  stores.closed = await createStore({ name: 'Botika Closed', branch: 'Payatas', businessType: 'pharmacy', status: 'suspended' });

  const card = await createCard();
  token = cardholderToken(await createAccount(card), card);
  const add = (store, createdAt, discountType, discountCentavos) =>
    insertTransaction({ cardholder: card, store, createdAt, discountType, totalCentavos: 100_000, discountCentavos });

  tx.t1 = await add(stores.botikaUno, manila(2026, 11, 3, 10), 'twenty', 1_786);
  tx.t2 = await add(stores.grocer, manila(2026, 11, 19, 23, 59), 'five', 500);
  tx.t3 = await add(stores.botikaDos, manila(2026, 11, 20, 0, 0), 'twenty', 3_000);
  tx.t4 = await add(stores.grocer, manila(2026, 11, 20, 18), 'five', 700);
  tx.t5 = await add(stores.cafe, manila(2026, 12, 1, 12), 'mixed', 9_000);
  tx.t6 = await add(stores.closed, manila(2026, 12, 5, 12), 'twenty', 2_000);

  // Another cardholder's transaction must never show up.
  const other = await createCard();
  tx.others = await insertTransaction({
    cardholder: other,
    store: stores.botikaUno,
    createdAt: manila(2026, 11, 20, 12),
    totalCentavos: 500_000,
    discountCentavos: 99_999,
  });

  const empty = await createCard({ cardType: 'pwd' });
  emptyToken = cardholderToken(await createAccount(empty), empty);
});

after(() => api?.stop());

const get = (path, as = token) => api.call('GET', path, { token: as });
const refs = (res) => res.body.items.map((t) => t.reference);

describe('GET /beneficiary/savings-summary', () => {
  it('totals and per discount type, for the signed-in cardholder only', async () => {
    const res = await get('/beneficiary/savings-summary');
    assert.equal(res.status, 200);
    assert.deepEqual(res.body, {
      totalDiscountCentavos: 1_786 + 500 + 3_000 + 700 + 9_000 + 2_000,
      transactionCount: 6,
      withoutAmountCount: 0,
      byDiscountType: {
        twenty: { discountCentavos: 6_786, transactionCount: 3 },
        five: { discountCentavos: 1_200, transactionCount: 2 },
        mixed: { discountCentavos: 9_000, transactionCount: 1 },
      },
    });
  });

  it('from and to are whole Manila days (23:59 the day before is left out)', async () => {
    const res = await get('/beneficiary/savings-summary?from=2026-11-20&to=2026-11-20');
    assert.equal(res.status, 200);
    assert.equal(res.body.totalDiscountCentavos, 3_700);
    assert.equal(res.body.transactionCount, 2);
    assert.deepEqual(res.body.byDiscountType.twenty, { discountCentavos: 3_000, transactionCount: 1 });
    assert.deepEqual(res.body.byDiscountType.five, { discountCentavos: 700, transactionCount: 1 });
    assert.deepEqual(res.body.byDiscountType.mixed, { discountCentavos: 0, transactionCount: 0 });
  });

  it('from only, and to only', async () => {
    const fromDec = await get('/beneficiary/savings-summary?from=2026-12-01');
    assert.equal(fromDec.body.totalDiscountCentavos, 11_000);
    assert.equal(fromDec.body.transactionCount, 2);
    const toNov19 = await get('/beneficiary/savings-summary?to=2026-11-19');
    assert.equal(toNov19.body.totalDiscountCentavos, 2_286);
    assert.equal(toNov19.body.transactionCount, 2);
  });

  it('a cardholder with no transactions gets zeros for every type', async () => {
    const res = await get('/beneficiary/savings-summary', emptyToken);
    assert.deepEqual(res.body, {
      totalDiscountCentavos: 0,
      transactionCount: 0,
      withoutAmountCount: 0,
      byDiscountType: {
        twenty: { discountCentavos: 0, transactionCount: 0 },
        five: { discountCentavos: 0, transactionCount: 0 },
        mixed: { discountCentavos: 0, transactionCount: 0 },
      },
    });
  });

  it('discounts that are not known yet are left out and counted apart', async () => {
    const card = await createCard();
    const as = cardholderToken(await createAccount(card), card);
    const add = (values) => insertTransaction({ cardholder: card, store: stores.botikaUno, ...values });
    const good = await add({ discountCentavos: 1_000 });
    const mixed = await add({ discountCentavos: 400, discountType: 'mixed' });
    const partlyRead = await add({
      totalCentavos: null,
      discountCentavos: 300,
      reviewReasons: ['unclear'],
    });
    const unread = await add({
      totalCentavos: null,
      discountCentavos: null,
      discountType: null,
      reviewReasons: ['unclear'],
    });
    const wrong = await add({ discountCentavos: 9_999, reviewReasons: ['wrongValues'] });

    const savings = await get('/beneficiary/savings-summary', as);
    assert.equal(savings.body.totalDiscountCentavos, 1_400);
    assert.equal(savings.body.transactionCount, 2);
    assert.equal(savings.body.withoutAmountCount, 3);

    // All five are in the history; the unknown amounts are empty, never 0.
    const history = await get('/beneficiary/transactions', as);
    assert.equal(history.body.total, 5);
    const discounts = Object.fromEntries(
      history.body.items.map((t) => [t.reference, t.discountCentavos]),
    );
    assert.deepEqual(discounts, {
      [good.reference]: 1_000,
      [mixed.reference]: 400,
      [partlyRead.reference]: null,
      [unread.reference]: null,
      [wrong.reference]: null,
    });
    for (const item of history.body.items) {
      for (const hidden of ['flags', 'cashierName', 'reviewReasons']) {
        assert.equal(hidden in item, false, hidden);
      }
    }
    // A type filter leaves out receipts whose type is not known.
    const twenty = await get('/beneficiary/transactions?discountType=twenty', as);
    assert.deepEqual(refs(twenty), [good.reference]);

    // Confirmed by staff with the right amount: counted.
    await Transaction.updateOne(
      { reference: wrong.reference },
      { $set: { discountCentavos: 999, receiptStatus: 'ok' } },
    );
    const later = await get('/beneficiary/savings-summary', as);
    assert.equal(later.body.totalDiscountCentavos, 2_399);
    assert.equal(later.body.withoutAmountCount, 2);
  });

  it('a date that does not exist is a 400', async () => {
    const res = await get('/beneficiary/savings-summary?from=2026-02-30');
    assert.equal(res.status, 400);
    assert.equal(res.body.error.code, 'VALIDATION_ERROR');
  });
});

describe('GET /beneficiary/establishments', () => {
  const names = (res) => res.body.items.map((e) => e.name);

  it('active stores only, sorted by name in any case, with name, branch and businessType only', async () => {
    const res = await get('/beneficiary/establishments');
    assert.equal(res.status, 200);
    assert.deepEqual(names(res), [
      'botika dos',
      'Cafe (Test) Kitchen',
      'Grocer Kamuning',
      'Other Shop',
      'SAMPLE Botika Uno',
    ]);
    assert.equal(res.body.total, 5);
    assert.deepEqual(res.body.items[0], { name: 'botika dos', branch: 'Commonwealth', businessType: 'pharmacy' });
    for (const item of res.body.items) {
      assert.deepEqual(Object.keys(item).sort(), ['branch', 'businessType', 'name']);
    }
    const raw = JSON.stringify(res.body);
    for (const secret of ['username', 'passwordHash', 'pinHash', 'branchCode', '_id', 'status']) {
      assert.equal(raw.includes(secret), false, `response must not contain ${secret}`);
    }
  });

  it('pages with page and limit, and gives the total', async () => {
    const pages = [];
    for (let page = 1; page <= 4; page += 1) {
      const res = await get(`/beneficiary/establishments?limit=2&page=${page}`);
      assert.equal(res.body.total, 5);
      assert.equal(res.body.page, page);
      assert.equal(res.body.limit, 2);
      pages.push(names(res));
    }
    assert.deepEqual(pages, [
      ['botika dos', 'Cafe (Test) Kitchen'],
      ['Grocer Kamuning', 'Other Shop'],
      ['SAMPLE Botika Uno'],
      [],
    ]);
  });

  it('name search: any case, any part of the name, symbols taken literally', async () => {
    const botika = await get('/beneficiary/establishments?q=BOTIKA');
    assert.deepEqual(names(botika), ['botika dos', 'SAMPLE Botika Uno']);
    const brackets = await get(`/beneficiary/establishments?q=${encodeURIComponent('(test)')}`);
    assert.deepEqual(names(brackets), ['Cafe (Test) Kitchen']);
    const pattern = await get(`/beneficiary/establishments?q=${encodeURIComponent('.*')}`);
    assert.deepEqual(names(pattern), []);
    assert.equal(pattern.body.total, 0);
  });

  it('businessType filter, alone and with a search', async () => {
    const pharmacies = await get('/beneficiary/establishments?businessType=pharmacy');
    assert.deepEqual(names(pharmacies), ['botika dos', 'SAMPLE Botika Uno']);
    const uno = await get('/beneficiary/establishments?businessType=pharmacy&q=uno');
    assert.deepEqual(names(uno), ['SAMPLE Botika Uno']);
  });

  it('an unknown businessType or a limit over 100 is a 400', async () => {
    for (const query of ['businessType=bar', 'limit=101', 'page=0']) {
      const res = await get(`/beneficiary/establishments?${query}`);
      assert.equal(res.status, 400, query);
      assert.equal(res.body.error.code, 'VALIDATION_ERROR');
    }
  });
});

describe('GET /beneficiary/transactions filters', () => {
  it('no filter: own transactions only, newest first', async () => {
    const res = await get('/beneficiary/transactions');
    assert.equal(res.status, 200);
    assert.deepEqual(refs(res), [tx.t6, tx.t5, tx.t4, tx.t3, tx.t2, tx.t1].map((t) => t.reference));
    assert.equal(res.body.total, 6);
    assert.equal(refs(res).includes(tx.others.reference), false);
  });

  it('discountType', async () => {
    const res = await get('/beneficiary/transactions?discountType=five');
    assert.deepEqual(refs(res), [tx.t4.reference, tx.t2.reference]);
    assert.equal(res.body.total, 2);
  });

  it('businessType of the store, including a suspended store', async () => {
    const pharmacy = await get('/beneficiary/transactions?businessType=pharmacy');
    assert.deepEqual(refs(pharmacy), [tx.t6.reference, tx.t3.reference, tx.t1.reference]);
    const grocery = await get('/beneficiary/transactions?businessType=grocery');
    assert.deepEqual(refs(grocery), [tx.t4.reference, tx.t2.reference]);
    const other = await get('/beneficiary/transactions?businessType=other');
    assert.deepEqual(refs(other), []);
    assert.equal(other.body.total, 0);
  });

  it('filters combine with each other and with from/to', async () => {
    const mixedCafe = await get('/beneficiary/transactions?businessType=restaurant&discountType=mixed');
    assert.deepEqual(refs(mixedCafe), [tx.t5.reference]);
    const novPharmacy = await get(
      '/beneficiary/transactions?businessType=pharmacy&from=2026-11-20&to=2026-11-30',
    );
    assert.deepEqual(refs(novPharmacy), [tx.t3.reference]);
    const twentyUpToNov19 = await get('/beneficiary/transactions?discountType=twenty&to=2026-11-19');
    assert.deepEqual(refs(twentyUpToNov19), [tx.t1.reference]);
  });

  it('unknown filter values are a 400', async () => {
    for (const query of ['discountType=ten', 'businessType=bar']) {
      const res = await get(`/beneficiary/transactions?${query}`);
      assert.equal(res.status, 400, query);
      assert.equal(res.body.error.code, 'VALIDATION_ERROR');
    }
  });
});
