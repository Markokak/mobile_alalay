// testEnv must stay the first import: it sets the environment before any
// src module reads it.
import './testEnv.js';

import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose from 'mongoose';

import { createApp } from '../../src/app.js';
import { connectDb, disconnectDb } from '../../src/db/connect.js';
import { Cardholder, Establishment, Transaction, User } from '../../src/models/index.js';
import { hashSecret } from '../../src/services/passwords.js';
import { signSessionToken } from '../../src/services/tokens.js';
import { toBusinessDateOnly } from '../../src/utils/week.js';

export const DAY_MS = 24 * 60 * 60 * 1000;

/** The first bytes of a JPEG: enough for the server to accept it as a photo. */
export const PHOTO = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00]);

/**
 * Starts an in-memory MongoDB (never Atlas) and the API on a free local port.
 * - `call(method, path, { token, body, headers })` sends JSON (or a FormData body).
 * - `save(token, sale, { photo })` sends `POST /transactions` like the cashier
 *   app: the values and the receipt photo in one request.
 * Both return `{ status, headers, body }`.
 */
export async function startApi() {
  const mongod = await MongoMemoryServer.create();
  const uri = mongod.getUri();
  if (!uri.startsWith('mongodb://127.0.0.1:')) {
    await mongod.stop();
    throw new Error('Tests run only against a local in-memory MongoDB.');
  }
  await connectDb(uri);
  // Build every index first (the no-double-saving test relies on one).
  await Promise.all(mongoose.modelNames().map((name) => mongoose.model(name).init()));

  const server = await new Promise((resolve) => {
    const s = createApp().listen(0, '127.0.0.1', () => resolve(s));
  });
  const base = `http://127.0.0.1:${server.address().port}/v1`;

  async function call(method, path, { token, body, headers = {} } = {}) {
    const json = body !== undefined && !(body instanceof FormData);
    const res = await fetch(base + path, {
      method,
      headers: {
        ...(json ? { 'content-type': 'application/json' } : {}),
        ...(token ? { authorization: `Bearer ${token}` } : {}),
        ...headers,
      },
      body: json ? JSON.stringify(body) : body,
    });
    const text = await res.text();
    let parsed = null;
    if (text) {
      try {
        parsed = JSON.parse(text);
      } catch {
        parsed = text;
      }
    }
    return { status: res.status, headers: res.headers, body: parsed };
  }

  function save(token, sale, { photo = PHOTO } = {}) {
    const form = new FormData();
    form.append('data', JSON.stringify(sale));
    if (photo) form.append('image', new Blob([photo], { type: 'image/jpeg' }), 'receipt.jpg');
    return call('POST', '/transactions', { token, body: form });
  }

  async function stop() {
    server.closeAllConnections();
    await new Promise((resolve) => server.close(resolve));
    await disconnectDb();
    await mongod.stop();
  }

  return { uri, base, call, save, stop };
}

// ---------------------------------------------------------------------------
// Test data
// ---------------------------------------------------------------------------

let counter = 0;
const next = () => {
  counter += 1;
  return counter;
};

export async function createStore(overrides = {}) {
  const n = next();
  return Establishment.create({
    name: `Test Store ${n}`,
    branch: 'Main',
    branchCode: `TEST-${n}`,
    businessType: 'pharmacy',
    username: `store${n}`,
    passwordHash: 'not-a-real-hash',
    ...overrides,
  });
}

/** Card with a new test ID number. */
export async function createCard(overrides = {}) {
  const n = String(next()).padStart(4, '0');
  const cardType = overrides.cardType ?? 'sc';
  return Cardholder.create({
    idNumber: `${cardType === 'pwd' ? 'PWD' : 'SC'}-TEST-${n}-0001`,
    cardType,
    displayName: `Test Holder ${n}`,
    barangay: 'Batasan Hills',
    ...overrides,
  });
}

export const TEST_PIN = '482915';

/** Activated Beneficiary App account for a card, its PIN entered just now. */
export async function createAccount(cardholder, overrides = {}) {
  const user = await User.create({
    cardholderId: cardholder._id,
    role: 'cardholder',
    consentAt: new Date(),
    pinHash: await hashSecret(TEST_PIN),
    pinVerifiedAt: new Date(),
    sessionId: `test-session-${next()}`,
    ...overrides,
  });
  await Cardholder.updateOne(
    { _id: cardholder._id },
    { $set: { userId: user._id, claimedAt: new Date() } },
  );
  return user;
}

export const storeToken = (store) =>
  signSessionToken({ sub: store.id, role: 'establishment', establishmentId: store.id }).token;

/** The token of the phone that is signed in to the account. */
export const cardholderToken = (user, cardholder) =>
  signSessionToken({
    sub: user.id,
    role: 'cardholder',
    cardholderId: cardholder.id,
    sid: user.sessionId,
  }).token;

/** A session token the server signed for any payload, e.g. a role it no longer accepts. */
export const tokenWith = (payload) => signSessionToken(payload).token;

let referenceSeq = 0;

/**
 * Transaction written straight to the database at a chosen time (`ALY-99-…`).
 * Mixed receipts and receipts with `reviewReasons` need review.
 */
export async function insertTransaction({ cardholder, store, createdAt = new Date(), ...values }) {
  referenceSeq += 1;
  const tx = new Transaction({
    reference: `ALY-99-${String(referenceSeq).padStart(7, '0')}`,
    cardholderId: cardholder._id,
    establishmentId: store._id,
    cashierName: 'Test Cashier',
    cardType: cardholder.cardType,
    discountType: 'twenty',
    totalCentavos: 10_000,
    discountCentavos: 1_786,
    ...values,
    createdAt,
    updatedAt: createdAt,
  });
  await tx.save({ timestamps: false });
  return tx;
}

/** Values for `save` (a 20% sale by "Test Cashier"). */
export const saleBody = (cardholder, overrides = {}) => ({
  idNumber: cardholder.idNumber,
  cashierName: 'Test Cashier',
  totalCentavos: 10_000,
  discountCentavos: 1_786,
  discountType: 'twenty',
  ...overrides,
});

// ---------------------------------------------------------------------------
// Manila dates
// ---------------------------------------------------------------------------

/** UTC instant of a Manila wall-clock time (UTC+8). */
export const manila = (year, month, day, hour = 0, minute = 0) =>
  new Date(Date.UTC(year, month - 1, day, hour - 8, minute));

/** Date-only value (UTC midnight) of the Manila date `days` from today. */
export const manilaDateOnly = (days = 0) =>
  new Date(toBusinessDateOnly(new Date()).getTime() + days * DAY_MS);

/** `YYYY-MM-DD` of the Manila date `days` from today. */
export const manilaDay = (days = 0) => manilaDateOnly(days).toISOString().slice(0, 10);
