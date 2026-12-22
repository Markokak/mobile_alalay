// testEnv must stay the first import: it sets the environment before any
// src module reads it.
import './testEnv.js';

import { MongoMemoryServer } from 'mongodb-memory-server';
import mongoose from 'mongoose';

import { createApp } from '../../src/app.js';
import { connectDb, disconnectDb } from '../../src/db/connect.js';
import { Cardholder, Cashier, Establishment, Transaction, User } from '../../src/models/index.js';
import { hashSecret } from '../../src/services/passwords.js';
import { signSessionToken } from '../../src/services/tokens.js';
import { toBusinessDateOnly } from '../../src/utils/week.js';

export const DAY_MS = 24 * 60 * 60 * 1000;

/**
 * Starts an in-memory MongoDB (never Atlas) and the API on a free local port.
 * `call(method, path, { token, body, headers })` returns `{ status, headers, body }`.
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
    const res = await fetch(base + path, {
      method,
      headers: {
        ...(body === undefined ? {} : { 'content-type': 'application/json' }),
        ...(token ? { authorization: `Bearer ${token}` } : {}),
        ...headers,
      },
      body: body === undefined ? undefined : JSON.stringify(body),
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

  async function stop() {
    server.closeAllConnections();
    await new Promise((resolve) => server.close(resolve));
    await disconnectDb();
    await mongod.stop();
  }

  return { uri, call, stop };
}

// ---------------------------------------------------------------------------
// Test data
// ---------------------------------------------------------------------------

let counter = 0;
const next = () => {
  counter += 1;
  return counter;
};

/** Store with one active cashier, "Test Cashier". */
export async function createStore(overrides = {}) {
  const n = next();
  const store = await Establishment.create({
    name: `Test Store ${n}`,
    branch: 'Main',
    branchCode: `TEST-${n}`,
    businessType: 'pharmacy',
    username: `store${n}`,
    passwordHash: 'not-a-real-hash',
    pinHash: 'not-a-real-hash',
    ...overrides,
  });
  await Cashier.create({ establishmentId: store._id, name: 'Test Cashier' });
  return store;
}

/** Card with a new test ID number. Birthdate 1950-01-01. */
export async function createCard(overrides = {}) {
  const n = String(next()).padStart(4, '0');
  const cardType = overrides.cardType ?? 'sc';
  return Cardholder.create({
    idNumber: `${cardType === 'pwd' ? 'PWD' : 'SC'}-TEST-${n}-0001`,
    cardType,
    displayName: `Test Holder ${n}`,
    barangay: 'Batasan Hills',
    birthdate: new Date(Date.UTC(1950, 0, 1)),
    ...overrides,
  });
}

/** Claimed Beneficiary App account for a card. */
export async function createAccount(cardholder, password = 'test-pass-123') {
  const user = await User.create({
    cardholderId: cardholder._id,
    role: 'cardholder',
    passwordHash: await hashSecret(password),
    consentAt: new Date(),
  });
  await Cardholder.updateOne(
    { _id: cardholder._id },
    { $set: { userId: user._id, claimedAt: new Date() } },
  );
  return user;
}

export const storeToken = (store) =>
  signSessionToken({ sub: store.id, role: 'establishment', establishmentId: store.id }).token;

export const cardholderToken = (user, cardholder) =>
  signSessionToken({ sub: user.id, role: 'cardholder', cardholderId: cardholder.id }).token;

/** A session token the server signed for any payload, e.g. a role it no longer accepts. */
export const tokenWith = (payload) => signSessionToken(payload).token;

let referenceSeq = 0;

/** Transaction written straight to the database at a chosen time (`ALY-99-…`). */
export async function insertTransaction({
  cardholder,
  store,
  createdAt = new Date(),
  discountType = 'twenty',
  totalCentavos = 10_000,
  discountCentavos = 1_786,
}) {
  referenceSeq += 1;
  const tx = new Transaction({
    reference: `ALY-99-${String(referenceSeq).padStart(7, '0')}`,
    cardholderId: cardholder._id,
    establishmentId: store._id,
    cashierName: 'Test Cashier',
    cardType: cardholder.cardType,
    totalCentavos,
    discountCentavos,
    discountType,
    receiptStatus: discountType === 'mixed' ? 'needsReview' : 'ok',
    createdAt,
    updatedAt: createdAt,
  });
  await tx.save({ timestamps: false });
  return tx;
}

/** Body for `POST /transactions` (a 20% sale by "Test Cashier"). */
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
