// The harness must be the first import (it sets the test environment).
import {
  PHOTO,
  cardholderToken,
  createAccount,
  createCard,
  createStore,
  insertTransaction,
  manilaDateOnly,
  saleBody,
  startApi,
  storeToken,
} from '../helpers/harness.js';

import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import http from 'node:http';
import { after, before, describe, it } from 'node:test';

import mongoose from 'mongoose';

import { Cardholder, Counter, Transaction } from '../../src/models/index.js';
import { businessWeekRange, businessYear2 } from '../../src/utils/week.js';

let api;
let store;
let token;

before(async () => {
  api = await startApi();
  store = await createStore();
  token = storeToken(store);
});

after(() => api?.stop());

const save = (sale, as = token) => api.save(as, sale);
const savedFor = (card) => Transaction.countDocuments({ cardholderId: card._id });
const photoCount = () => mongoose.connection.db.collection('receiptImages.files').countDocuments();

describe('cashier on duty: a typed name', () => {
  it('any name is accepted, trimmed', async () => {
    const card = await createCard();
    const res = await save(saleBody(card, { cashierName: '  Ligaya Peña-Santos ' }));
    assert.equal(res.status, 201);
    assert.equal(res.body.transaction.cashierName, 'Ligaya Peña-Santos');
  });

  it('1 to 60 characters', async () => {
    const card = await createCard();
    for (const cashierName of ['A', 'a'.repeat(60), ` ${'a'.repeat(60)} `]) {
      assert.equal((await save(saleBody(card, { cashierName }))).status, 201);
    }
    for (const cashierName of ['', '   ', 'a'.repeat(61), undefined, 7]) {
      const res = await save(saleBody(card, { cashierName }));
      assert.equal(res.status, 400);
      assert.equal(res.body.error.code, 'VALIDATION_ERROR');
    }
    assert.equal(await savedFor(card), 3);
  });
});

describe('a receipt photo is always required', () => {
  it('no photo: 400 IMAGE_REQUIRED and nothing is saved', async () => {
    const card = await createCard();
    const res = await api.save(token, saleBody(card), { photo: null });
    assert.equal(res.status, 400);
    assert.equal(res.body.error.code, 'IMAGE_REQUIRED');
    assert.equal(await savedFor(card), 0);
  });

  it('a file that is not a JPEG or PNG: 415, even when it is sent as one', async () => {
    const card = await createCard();
    const res = await api.save(token, saleBody(card), { photo: Buffer.from('<html></html>') });
    assert.equal(res.status, 415);
    assert.equal(res.body.error.code, 'UNSUPPORTED_IMAGE');
    assert.equal(await savedFor(card), 0);
  });

  it('a photo over the size limit: 413 FILE_TOO_LARGE', async () => {
    const card = await createCard();
    const photo = Buffer.concat([PHOTO, Buffer.alloc(5 * 1024 * 1024)]);
    const res = await api.save(token, saleBody(card), { photo });
    assert.equal(res.status, 413);
    assert.equal(res.body.error.code, 'FILE_TOO_LARGE');
    assert.equal(await savedFor(card), 0);
  });

  it('the values alone, as plain JSON: 400 and nothing is saved', async () => {
    const card = await createCard();
    const res = await api.call('POST', '/transactions', { token, body: saleBody(card) });
    assert.equal(res.status, 400);
    assert.equal(res.body.error.code, 'VALIDATION_ERROR');
    assert.equal(await savedFor(card), 0);
  });

  it('an upload that was cut off: 400 UPLOAD_ERROR, not a server error', async () => {
    const card = await createCard();
    const body = [
      '--cut',
      'Content-Disposition: form-data; name="data"',
      '',
      JSON.stringify(saleBody(card)),
      '--cut',
      'Content-Disposition: form-data; name="image"; filename="receipt.jpg"',
      'Content-Type: image/jpeg',
      '',
      'half of a photo',
    ].join('\r\n');
    const res = await new Promise((resolve, reject) => {
      const req = http.request(`${api.base}/transactions`, {
        method: 'POST',
        headers: {
          authorization: `Bearer ${token}`,
          'content-type': 'multipart/form-data; boundary=cut',
        },
      });
      req.on('error', reject);
      req.on('response', async (response) => {
        let text = '';
        for await (const chunk of response) text += chunk;
        resolve({ status: response.statusCode, body: JSON.parse(text) });
      });
      req.end(body);
    });
    assert.equal(res.status, 400);
    assert.equal(res.body.error.code, 'UPLOAD_ERROR');
    assert.equal(await savedFor(card), 0);
  });

  it('the saved transaction has the photo, for the store and for the cardholder', async () => {
    const card = await createCard();
    const { body } = await save(saleBody(card));
    const { reference, receiptImageUrl } = body.transaction;
    assert.equal(receiptImageUrl, `/v1/transactions/${reference}/receipt-image`);
    const holder = cardholderToken(await createAccount(card), card);
    for (const as of [token, holder]) {
      const res = await fetch(`${api.base}/transactions/${reference}/receipt-image`, {
        headers: { authorization: `Bearer ${as}` },
      });
      assert.equal(res.status, 200);
      assert.equal(res.headers.get('content-type'), 'image/jpeg');
      assert.deepEqual(Buffer.from(await res.arrayBuffer()), PHOTO);
    }
  });

  it('when the transaction cannot be saved, its photo is removed again', async () => {
    const card = await createCard();
    const { body } = await save(saleBody(card));
    const photos = await photoCount();
    // The next reference is taken already, so saving the transaction fails.
    const counterId = `txn-${businessYear2()}`;
    await Counter.updateOne({ _id: counterId }, { $inc: { seq: -1 } });
    const res = await save(saleBody(card));
    assert.equal(res.status, 409);
    assert.equal(await photoCount(), photos);
    assert.equal(await savedFor(card), 1);
    assert.equal((await Transaction.find({ cardholderId: card._id }))[0].reference, body.transaction.reference);
  });
});

describe('needs review', () => {
  const stored = (res) => Transaction.findOne({ reference: res.body.transaction.reference }).lean();
  const values = ({ totalCentavos, discountCentavos, discountType, itemCategories }) => ({
    totalCentavos,
    discountCentavos,
    discountType,
    itemCategories,
  });
  const nothingRead = {
    totalCentavos: null,
    discountCentavos: null,
    discountType: null,
    itemCategories: [],
  };

  it('a clear receipt is ok, with no reason', async () => {
    const res = await save(saleBody(await createCard()));
    assert.equal(res.body.transaction.receiptStatus, 'ok');
    assert.deepEqual(res.body.transaction.reviewReasons, []);
  });

  it('a mixed receipt is always saved for review', async () => {
    const res = await save(saleBody(await createCard(), { discountType: 'mixed' }));
    assert.equal(res.status, 201);
    assert.equal(res.body.transaction.receiptStatus, 'needsReview');
    assert.deepEqual(res.body.transaction.reviewReasons, ['mixed']);
    assert.equal(res.body.transaction.discountCentavos, 1_786);
  });

  it('an unclear receipt keeps empty values empty: null, never 0', async () => {
    const card = await createCard();
    const all = await save({
      idNumber: card.idNumber,
      cashierName: 'Test Cashier',
      reviewReasons: ['unclear'],
    });
    assert.equal(all.status, 201);
    assert.equal(all.body.transaction.receiptStatus, 'needsReview');
    assert.deepEqual(values(all.body.transaction), nothingRead);
    assert.deepEqual(values(await stored(all)), nothingRead);

    // What could be read is stored for the reviewer, but not sent to the apps.
    const some = await save(saleBody(card, { totalCentavos: null, reviewReasons: ['unclear'] }));
    assert.equal(some.status, 201);
    assert.deepEqual(values(some.body.transaction), nothingRead);
    const inDatabase = await stored(some);
    assert.equal(inDatabase.totalCentavos, null);
    assert.equal(inDatabase.discountCentavos, 1_786);
  });

  it('empty values are refused when the receipt does not need review', async () => {
    const card = await createCard();
    for (const field of ['totalCentavos', 'discountCentavos', 'discountType']) {
      for (const empty of [null, undefined]) {
        const res = await save(saleBody(card, { [field]: empty }));
        assert.equal(res.status, 400, field);
        assert.deepEqual(res.body.error.details.issues.map((i) => i.path), [field]);
      }
    }
    assert.equal(await savedFor(card), 0);
  });

  it('values the cashier reported as wrong are kept for the reviewer but not sent to the apps', async () => {
    const card = await createCard();
    const res = await save(
      saleBody(card, { itemCategories: ['medicine'], reviewReasons: ['wrongValues', 'wrongValues'] }),
    );
    assert.equal(res.status, 201);
    const { reference, reviewReasons } = res.body.transaction;
    assert.deepEqual(reviewReasons, ['wrongValues']);
    assert.deepEqual(values(res.body.transaction), nothingRead);
    const inDatabase = await stored(res);
    assert.equal(inDatabase.totalCentavos, 10_000);
    assert.equal(inDatabase.discountCentavos, 1_786);
    assert.deepEqual(inDatabase.itemCategories, ['medicine']);

    // The Web Portal corrects the values and confirms the receipt.
    await Transaction.updateOne(
      { reference },
      { $set: { discountCentavos: 1_700, receiptStatus: 'ok', reviewedAt: new Date() } },
    );
    const reviewed = await api.call('GET', `/transactions/${reference}`, { token });
    assert.equal(reviewed.body.transaction.receiptStatus, 'ok');
    assert.equal(reviewed.body.transaction.totalCentavos, 10_000);
    assert.equal(reviewed.body.transaction.discountCentavos, 1_700);
  });

  it('an unknown reason, 0 or a negative amount, or a discount over the total: 400', async () => {
    const card = await createCard();
    for (const wrong of [
      { reviewReasons: ['other'] },
      { discountCentavos: 0 },
      { totalCentavos: 0, discountCentavos: null, reviewReasons: ['unclear'] },
      { discountCentavos: -1 },
      { totalCentavos: 10.5 },
      { totalCentavos: 1_000, reviewReasons: ['wrongValues'] },
    ]) {
      const res = await save(saleBody(card, wrong));
      assert.equal(res.status, 400);
      assert.equal(res.body.error.code, 'VALIDATION_ERROR');
    }
    assert.equal(await savedFor(card), 0);
  });

  it('the database model has the same rule, and a reviewed mixed receipt stays reviewed', async () => {
    const card = await createCard();
    await assert.rejects(
      insertTransaction({ cardholder: card, store, discountCentavos: null }),
      (err) => err.name === 'ValidationError' && 'discountCentavos' in err.errors,
    );
    const mixed = await insertTransaction({ cardholder: card, store, discountType: 'mixed' });
    assert.equal(mixed.receiptStatus, 'needsReview');
    mixed.receiptStatus = 'ok';
    await mixed.save();
    assert.equal((await Transaction.findById(mixed._id)).receiptStatus, 'ok');
  });
});

describe('no flags', () => {
  it('many transactions in one day and a week over PHP 125 set no flag', async () => {
    const card = await createCard();
    const over = { discountType: 'five', totalCentavos: 200_000, discountCentavos: 10_000 };
    for (let i = 0; i < 5; i += 1) {
      const res = await save(saleBody(card, { ...over, flags: ['overBnpcWeeklyCap'], cashierCorrected: true }));
      assert.equal(res.status, 201);
      assert.equal('flags' in res.body.transaction, false);
      assert.equal('cashierCorrected' in res.body.transaction, false);
    }
    const all = await Transaction.find({ cardholderId: card._id }).lean();
    assert.equal(all.length, 5);
    for (const tx of all) {
      assert.deepEqual(tx.flags, []);
      assert.equal(tx.cashierCorrected, false);
    }
  });

  it('flags stored earlier stay in the database', async () => {
    const card = await createCard();
    const old = await insertTransaction({ cardholder: card, store, flags: ['unusualFrequency'] });
    const res = await api.call('GET', `/transactions/${old.reference}`, { token });
    assert.equal(res.status, 200);
    assert.equal('flags' in res.body.transaction, false);
    assert.deepEqual((await Transaction.findById(old._id)).flags, ['unusualFrequency']);
  });
});

describe('weekly 5% total (PHP 125 limit, Monday 00:00 to Monday 00:00 Manila)', () => {
  const five = (total, discount, more = {}) =>
    ({ discountType: 'five', totalCentavos: total, discountCentavos: discount, ...more });

  it('adds up the 5% discounts of the week; going past the limit still saves', async () => {
    const card = await createCard();
    await insertTransaction({ cardholder: card, store, ...five(200_000, 10_000) });

    const atCap = await save(saleBody(card, five(50_000, 2_500)));
    assert.equal(atCap.status, 201);
    assert.equal(atCap.body.bnpcWeek.usedCentavos, 12_500);
    assert.equal(atCap.body.bnpcWeek.remainingCentavos, 0);

    const over = await save(saleBody(card, five(2_000, 100)));
    assert.equal(over.status, 201);
    assert.equal(over.body.bnpcWeek.usedCentavos, 12_600);
    assert.equal(over.body.bnpcWeek.capCentavos, 12_500);
    assert.equal(over.body.bnpcWeek.remainingCentavos, 0);
    assert.equal(over.body.bnpcWeek.transactionCount, 3);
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
    assert.equal(res.body.bnpcWeek.usedCentavos, 1_000);
  });

  it('20% and mixed receipts do not count', async () => {
    const card = await createCard();
    await save(saleBody(card));
    const mixed = { discountType: 'mixed', totalCentavos: 300_000, discountCentavos: 50_000 };
    await save(saleBody(card, mixed));
    const res = await save(saleBody(card, five(20_000, 1_000)));
    assert.equal(res.body.bnpcWeek.usedCentavos, 1_000);
  });

  it('a receipt that needs review counts only after staff confirmed it', async () => {
    const card = await createCard();
    const res = await save(saleBody(card, five(20_000, 1_000, { reviewReasons: ['unclear'] })));
    assert.equal(res.body.bnpcWeek.usedCentavos, 0);
    assert.equal(res.body.bnpcWeek.transactionCount, 0);

    const { reference } = res.body.transaction;
    const usage = async () =>
      (await api.call('GET', `/cards/${card.idNumber}/bnpc-usage`, { token })).body.usedCentavos;
    // Reviewed, but the receipt could not be confirmed.
    await Transaction.updateOne({ reference }, { $set: { reviewedAt: new Date() } });
    assert.equal(await usage(), 0);
    // Reviewed and confirmed.
    await Transaction.updateOne({ reference }, { $set: { receiptStatus: 'ok' } });
    assert.equal(await usage(), 1_000);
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
    const photos = await photoCount();
    const clientRequestId = randomUUID();
    const results = await Promise.all(
      Array.from({ length: 5 }, () => save(saleBody(card, { clientRequestId }))),
    );
    assert.deepEqual(results.map((r) => r.status).sort(), [200, 200, 200, 200, 201]);
    assert.equal(new Set(results.map((r) => r.body.transaction.reference)).size, 1);
    assert.equal(await Transaction.countDocuments({ cardholderId: card._id }), 1);
    // And only one photo is kept.
    assert.equal(await photoCount(), photos + 1);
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

  it('a retry without the photo still gets the saved transaction', async () => {
    const card = await createCard();
    const clientRequestId = randomUUID();
    const first = await save(saleBody(card, { clientRequestId }));
    const again = await api.save(token, saleBody(card, { clientRequestId }), { photo: null });
    assert.equal(again.status, 200);
    assert.equal(again.body.transaction.reference, first.body.transaction.reference);
    assert.equal(await savedFor(card), 1);
  });

  it('without clientRequestId every request saves', async () => {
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
