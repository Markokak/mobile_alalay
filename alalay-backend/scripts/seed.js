/**
 * Loads SAMPLE (synthetic) data. Idempotent: creates what is missing and
 * never updates or deletes existing documents.
 *
 *   npm run seed
 */
import { readFile } from 'node:fs/promises';

import { env } from '../src/config/env.js';
import { connectDb, disconnectDb } from '../src/db/connect.js';
import { Announcement, Cardholder, Establishment, Transaction } from '../src/models/index.js';
import { hashSecret } from '../src/services/passwords.js';
import { receiptImagePath, saveReceiptImage } from '../src/services/receiptImages.js';
import { nextReference } from '../src/services/reference.js';
import { parseDateOnly, toBusinessDateOnly } from '../src/utils/week.js';

const DAY_MS = 24 * 60 * 60 * 1000;
const YEAR = 365;

// [idNumber, displayName, barangay, birthdate, status, expiry]
// expiry: days from the day the seed runs (Manila date), so each sample card
// keeps its state whenever it is seeded. Negative = already expired.
// null = no expiry date (some IDs are valid for life).
const CARDHOLDERS = [
  ['SC-DEMO-0187-2041', 'SAMPLE Rosa Dela Cruz', 'Batasan Hills', '1955-03-14', 'active', 3 * YEAR],
  ['SC-DEMO-3310-7781', 'SAMPLE Ernesto Villanueva', 'Commonwealth', '1950-07-02', 'inactive', null],
  ['SC-DEMO-4402-1150', 'SAMPLE Lourdes Bautista', 'Holy Spirit', '1958-11-23', 'active', null],
  ['SC-DEMO-5521-0093', 'SAMPLE Benjamin Ramos', 'Payatas', '1961-01-30', 'active', 2 * YEAR],
  ['SC-DEMO-6630-4417', 'SAMPLE Teresita Garcia', 'Tandang Sora', '1947-05-18', 'active', null],
  ['SC-DEMO-7740-2268', 'SAMPLE Felipe Santiago', 'Novaliches Proper', '1956-04-04', 'active', YEAR],
  ['SC-DEMO-8850-1029', 'SAMPLE Corazon Lim', 'Holy Spirit', '1949-10-21', 'active', -30],
  ['SC-DEMO-9960-5512', 'SAMPLE Amelia Flores', 'Commonwealth', '1952-08-15', 'revoked', YEAR],
  ['PWD-DEMO-1201-3344', 'SAMPLE Miguel Torres', 'Batasan Hills', '1990-09-09', 'active', 3 * YEAR],
  ['PWD-DEMO-2210-5566', 'SAMPLE Angela Mendoza', 'Bagong Silangan', '1985-02-14', 'active', null],
  ['PWD-DEMO-3320-7788', 'SAMPLE Ramon Aquino', 'Commonwealth', '1978-12-01', 'inactive', null],
  ['PWD-DEMO-4430-9900', 'SAMPLE Clarissa Navarro', 'Kamuning', '2001-06-06', 'active', 5 * YEAR],
  ['PWD-DEMO-5540-2201', 'SAMPLE Paolo Reyes', 'Payatas', '1993-04-27', 'active', -1],
];

/** Date only (UTC midnight) of the Manila date `days` from today. */
function manilaDateFromToday(days) {
  return new Date(toBusinessDateOnly(new Date()).getTime() + days * DAY_MS);
}

const MUST_NOT_EXIST = 'SC-DEMO-0000-0000';

const ESTABLISHMENT = {
  name: 'Botika Demo',
  branch: 'Batasan Hills (SAMPLE)',
  branchCode: 'BOTIKA-DEMO-01',
  businessType: 'pharmacy',
  username: 'botika.demo',
};

// [daysAgo, cardholder idNumber, cashier, total, discount, discountType, categories, reviewReasons]
const TRANSACTIONS = [
  [0, 'SC-DEMO-0187-2041', 'Marisol Santos', 47000, 8393, 'twenty', ['medicine']],
  [0, 'PWD-DEMO-1201-3344', 'Juan Reyes', 128000, 22857, 'twenty', ['medicine']],
  [1, 'SC-DEMO-4402-1150', 'Ana Cruz', 125000, 6250, 'five', ['bnpc']],
  [1, 'SC-DEMO-5521-0093', 'Marisol Santos', 35000, 6250, 'twenty', ['medicine']],
  [2, 'PWD-DEMO-2210-5566', 'Juan Reyes', 89000, 15893, 'twenty', ['medicine']],
  [2, 'SC-DEMO-0187-2041', 'Ana Cruz', 100000, 5000, 'five', ['bnpc']],
  // Needs review: nothing could be read from the photo.
  [2, 'SC-DEMO-7740-2268', 'Juan Reyes', null, null, null, [], ['unclear']],
  // Needs review: the cashier reported that a value was read wrong.
  [3, 'PWD-DEMO-1201-3344', 'Ana Cruz', 96000, 1714, 'twenty', ['medicine'], ['wrongValues']],
  [3, 'SC-DEMO-6630-4417', 'Marisol Santos', 200000, 22500, 'mixed', ['medicine', 'bnpc']],
  [3, 'PWD-DEMO-4430-9900', 'Juan Reyes', 56000, 10000, 'twenty', ['medicine']],
  [4, 'SC-DEMO-7740-2268', 'Ana Cruz', 72000, 12857, 'twenty', ['medicine']],
  [5, 'SC-DEMO-0187-2041', 'Marisol Santos', 64000, 11429, 'twenty', ['medicine']],
  [5, 'PWD-DEMO-1201-3344', 'Ana Cruz', 80000, 4000, 'five', ['bnpc']],
  [6, 'SC-DEMO-4402-1150', 'Juan Reyes', 43000, 7679, 'twenty', ['medicine']],
  // Before SC-DEMO-8850-1029 expired: still in that cardholder's history.
  [45, 'SC-DEMO-8850-1029', 'Ana Cruz', 52000, 9286, 'twenty', ['medicine']],
];

const ANNOUNCEMENTS = [
  {
    title: 'SAMPLE: Free flu vaccines for senior citizens',
    body: 'SAMPLE announcement. Senior citizens can get a free flu vaccine at their barangay health center every Saturday this month. Bring your OSCA ID.',
    targetCardType: 'sc',
    barangay: null,
    source: 'osca',
  },
  {
    title: 'SAMPLE: PWD ID renewal in Bagong Silangan',
    body: 'SAMPLE announcement. PDAO will hold a PWD ID renewal day at the Bagong Silangan barangay hall. Bring your old ID and one valid ID.',
    targetCardType: 'pwd',
    barangay: 'Bagong Silangan',
    source: 'pdao',
  },
  {
    title: 'SAMPLE: More Quezon City stores now use ALALAY',
    body: 'SAMPLE announcement. More pharmacies and groceries in Quezon City now record your SC and PWD discounts with ALALAY.',
    targetCardType: 'all',
    barangay: null,
    source: 'lgu',
  },
];

const count = { created: 0, skipped: 0 };

async function seedCardholders() {
  for (const [idNumber, displayName, barangay, birthdate, status, expiry] of CARDHOLDERS) {
    if (await Cardholder.exists({ idNumber })) {
      count.skipped += 1;
      continue;
    }
    await Cardholder.create({
      idNumber,
      cardType: idNumber.startsWith('PWD-') ? 'pwd' : 'sc',
      displayName,
      barangay,
      birthdate: parseDateOnly(birthdate),
      status,
      ...(expiry === null ? {} : { expiryDate: manilaDateFromToday(expiry) }),
    });
    count.created += 1;
  }
  if (await Cardholder.exists({ idNumber: MUST_NOT_EXIST })) {
    console.warn(`Warning: ${MUST_NOT_EXIST} exists but is meant to be unknown for testing.`);
  }
}

async function seedEstablishment() {
  const existing = await Establishment.findOne({ username: ESTABLISHMENT.username });
  if (existing) {
    count.skipped += 1;
    return existing;
  }
  if (env.seedEstablishmentPassword.length < 8) {
    throw new Error('Set SEED_ESTABLISHMENT_PASSWORD (at least 8 characters) in .env first.');
  }
  const est = await Establishment.create({
    ...ESTABLISHMENT,
    passwordHash: await hashSecret(env.seedEstablishmentPassword),
  });
  count.created += 1;
  return est;
}

async function seedTransactions(est) {
  if (await Transaction.exists({ establishmentId: est._id })) {
    count.skipped += TRANSACTIONS.length;
    return;
  }
  const now = Date.now();
  // Every transaction has a receipt photo: here one picture marked SAMPLE.
  const photo = await readFile(new URL('./sample-receipt.png', import.meta.url));
  for (const [i, row] of TRANSACTIONS.entries()) {
    const [daysAgo, idNumber, cashierName, total, discount, type, categories, reviewReasons] = row;
    const cardholder = await Cardholder.findOne({ idNumber });
    // Spread through the day, always in the past.
    const createdAt = new Date(now - daysAgo * DAY_MS - (i % 4) * 47 * 60 * 1000 - 5 * 60 * 1000);
    const reference = await nextReference(createdAt);
    await saveReceiptImage(reference, photo, 'image/png');
    const tx = new Transaction({
      reference,
      cardholderId: cardholder._id,
      establishmentId: est._id,
      cashierName,
      cardType: cardholder.cardType,
      totalCentavos: total,
      discountCentavos: discount,
      discountType: type,
      itemCategories: categories,
      reviewReasons: reviewReasons ?? [], // the model sets receiptStatus
      receiptImageUrl: receiptImagePath(reference),
      createdAt,
      updatedAt: createdAt,
    });
    await tx.save({ timestamps: false });
    count.created += 1;
  }
}

async function seedAnnouncements() {
  for (const a of ANNOUNCEMENTS) {
    if (await Announcement.exists({ title: a.title })) {
      count.skipped += 1;
      continue;
    }
    await Announcement.create(a);
    count.created += 1;
  }
}

async function main() {
  if (!env.mongodbUri) throw new Error('MONGODB_URI is not set.');
  await connectDb();
  await seedCardholders();
  const est = await seedEstablishment();
  await seedTransactions(est);
  await seedAnnouncements();
  console.log(`Seed done: ${count.created} created, ${count.skipped} already present.`);
  console.log(`Sample store login: username "${ESTABLISHMENT.username}" (password from SEED_ESTABLISHMENT_PASSWORD).`);
}

main()
  .catch((err) => {
    console.error('Seed failed:', err.message);
    process.exitCode = 1;
  })
  .finally(() => disconnectDb());
