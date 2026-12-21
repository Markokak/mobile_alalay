import crypto from 'node:crypto';

import { Router } from 'express';
import { z } from 'zod';

import { env } from '../config/env.js';
import { validate } from '../middleware/validate.js';
import { Cardholder, Cashier, Establishment, User } from '../models/index.js';
import { weeklyBnpcUsage } from '../services/bnpcUsage.js';
import { hashSecret, unusableHash, verifyAgainstDummy, verifySecret } from '../services/passwords.js';
import { signSessionToken } from '../services/tokens.js';
import {
  cardholderProfileView,
  establishmentView,
  userView,
} from '../services/views.js';
import { badRequest, conflict, unauthorized } from '../utils/httpError.js';
import { cardTypeFromIdNumber, isValidIdNumber, normalizeIdNumber } from '../utils/idNumber.js';
import { parseDateOnly } from '../utils/week.js';

const router = Router();

const authMode = () => (env.allowBypassAuth ? 'bypass' : 'password');
const nonEmpty = (max) => z.string().trim().min(1).max(max);

const loginBody = z.object({
  username: nonEmpty(100),
  password: z.string().min(1).max(200),
});

// Bypass accepts any non-empty values; the real path enforces the rules.
const claimBody = env.allowBypassAuth
  ? z.object({
      idNumber: nonEmpty(40),
      birthdate: nonEmpty(20),
      password: z.string().max(200).optional(),
      consent: z.boolean().optional(),
    })
  : z.object({
      idNumber: nonEmpty(40),
      birthdate: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Use YYYY-MM-DD.'),
      password: z.string().min(8).max(200),
      consent: z.literal(true, { message: 'The privacy notice must be accepted.' }),
    });

const beneficiaryLoginBody = z.object({
  idNumber: nonEmpty(40),
  password: z.string().min(1).max(200),
});

// ---------------------------------------------------------------------------
// Establishment App
// ---------------------------------------------------------------------------

/** TEMP bypass: finds the establishment by username or creates a DEV one. */
async function bypassEstablishment(username) {
  const key = username.toLowerCase();
  const existing = await Establishment.findOne({ username: key });
  if (existing) return existing;

  try {
    const est = await Establishment.create({
      name: `DEV ${username}`,
      branch: 'Development',
      branchCode: `DEV-${crypto.randomBytes(4).toString('hex').toUpperCase()}`,
      businessType: 'pharmacy',
      username: key,
      passwordHash: await unusableHash(),
      pinHash: await hashSecret(env.bypassDefaultPin),
    });
    await Cashier.create({ establishmentId: est._id, name: 'Dev Cashier' });
    return est;
  } catch (err) {
    // A parallel request created it first.
    if (err?.code === 11000) return Establishment.findOne({ username: key });
    throw err;
  }
}

router.post('/login', validate({ body: loginBody }), async (req, res) => {
  const { username, password } = req.valid.body;
  let est;

  if (env.allowBypassAuth) {
    est = await bypassEstablishment(username);
  } else {
    est = await Establishment.findOne({ username: username.toLowerCase() }).select('+passwordHash');
    const ok = est ? await verifySecret(password, est.passwordHash) : await verifyAgainstDummy(password);
    if (!ok) throw unauthorized('INVALID_CREDENTIALS', 'Wrong username or password.');
  }

  if (est.status === 'suspended') {
    throw unauthorized('ACCOUNT_SUSPENDED', 'This store account is suspended.');
  }
  await Establishment.updateOne({ _id: est._id }, { $set: { lastLoginAt: new Date() } });

  const session = signSessionToken({
    sub: est.id,
    role: 'establishment',
    establishmentId: est.id,
    ...(env.allowBypassAuth ? { bypass: true } : {}),
  });
  res.json({ ...session, authMode: authMode(), establishment: establishmentView(est) });
});

// ---------------------------------------------------------------------------
// Beneficiary App
// ---------------------------------------------------------------------------

const DEV_SHARED_ID = 'SC-DEV0-0000-0001';

/** TEMP bypass: existing cardholder, or a DEV record for unknown IDs. */
async function bypassCardholder(rawId, birthdate) {
  const normalized = normalizeIdNumber(rawId);
  const idNumber = isValidIdNumber(normalized) ? normalized : DEV_SHARED_ID;
  const existing = await Cardholder.findOne({ idNumber });
  if (existing) return existing;
  try {
    return await Cardholder.create({
      idNumber,
      cardType: cardTypeFromIdNumber(idNumber),
      displayName: 'DEV Cardholder',
      barangay: 'Unassigned',
      birthdate: parseDateOnly(birthdate ?? '') ?? new Date(Date.UTC(1950, 0, 1)),
    });
  } catch (err) {
    if (err?.code === 11000) return Cardholder.findOne({ idNumber });
    throw err;
  }
}

/** TEMP bypass: the cardholder's user, created and linked when missing. */
async function bypassUser(cardholder, password) {
  let user = await User.findOne({ cardholderId: cardholder._id, role: 'cardholder' });
  if (!user) {
    try {
      user = await User.create({
        cardholderId: cardholder._id,
        role: 'cardholder',
        passwordHash: password ? await hashSecret(password) : await unusableHash(),
        // Development only: bypass skips the consent screen.
        consentAt: new Date(),
      });
    } catch (err) {
      if (err?.code !== 11000) throw err;
      user = await User.findOne({ cardholderId: cardholder._id, role: 'cardholder' });
    }
  }
  if (!cardholder.userId) {
    await Cardholder.updateOne(
      { _id: cardholder._id, userId: { $exists: false } },
      { $set: { userId: user._id, claimedAt: new Date() } },
    );
  }
  return user;
}

async function beneficiarySession(user, cardholder, { bypass }) {
  const fresh = await Cardholder.findById(cardholder._id);
  const session = signSessionToken({
    sub: user.id,
    role: user.role,
    cardholderId: fresh.id,
    ...(bypass ? { bypass: true } : {}),
  });
  return {
    ...session,
    authMode: authMode(),
    user: userView(user),
    cardholder: cardholderProfileView(fresh, await weeklyBnpcUsage(fresh._id)),
  };
}

router.post('/claim', validate({ body: claimBody }), async (req, res) => {
  const body = req.valid.body;

  if (env.allowBypassAuth) {
    const cardholder = await bypassCardholder(body.idNumber, body.birthdate);
    const user = await bypassUser(cardholder, body.password);
    await User.updateOne({ _id: user._id }, { $set: { lastLoginAt: new Date() } });
    res.status(201).json(await beneficiarySession(user, cardholder, { bypass: true }));
    return;
  }

  const birthdate = parseDateOnly(body.birthdate);
  if (!birthdate) throw badRequest('VALIDATION_ERROR', 'Use a real date in YYYY-MM-DD form.');

  const mismatch = () => badRequest('CLAIM_MISMATCH', 'We could not match those details.');
  const cardholder = await Cardholder.findOne({ idNumber: normalizeIdNumber(body.idNumber) }).select(
    '+birthdate',
  );
  if (
    !cardholder ||
    cardholder.status !== 'active' ||
    cardholder.birthdate?.getTime() !== birthdate.getTime()
  ) {
    throw mismatch();
  }
  if (cardholder.userId) throw conflict('ALREADY_CLAIMED', 'This card already has an account.');

  let user;
  try {
    user = await User.create({
      cardholderId: cardholder._id,
      role: 'cardholder',
      passwordHash: await hashSecret(body.password),
      consentAt: new Date(),
      lastLoginAt: new Date(),
    });
  } catch (err) {
    if (err?.code === 11000) throw conflict('ALREADY_CLAIMED', 'This card already has an account.');
    throw err;
  }

  // Link only if nobody claimed the card in the meantime.
  const link = await Cardholder.updateOne(
    { _id: cardholder._id, userId: { $exists: false } },
    { $set: { userId: user._id, claimedAt: new Date() } },
  );
  if (link.modifiedCount !== 1) {
    await User.deleteOne({ _id: user._id });
    throw conflict('ALREADY_CLAIMED', 'This card already has an account.');
  }

  res.status(201).json(await beneficiarySession(user, cardholder, { bypass: false }));
});

router.post('/beneficiary/login', validate({ body: beneficiaryLoginBody }), async (req, res) => {
  const { idNumber, password } = req.valid.body;

  if (env.allowBypassAuth) {
    const cardholder = await bypassCardholder(idNumber);
    const user = await bypassUser(cardholder, password);
    await User.updateOne({ _id: user._id }, { $set: { lastLoginAt: new Date() } });
    res.json(await beneficiarySession(user, cardholder, { bypass: true }));
    return;
  }

  const cardholder = await Cardholder.findOne({ idNumber: normalizeIdNumber(idNumber) });
  const user = cardholder
    ? await User.findOne({ cardholderId: cardholder._id, role: 'cardholder' }).select('+passwordHash')
    : null;
  const ok = user ? await verifySecret(password, user.passwordHash) : await verifyAgainstDummy(password);
  if (!ok) throw unauthorized('INVALID_CREDENTIALS', 'Wrong ID number or password.');
  if (user.status !== 'active') {
    throw unauthorized('ACCOUNT_DISABLED', 'This account is disabled.');
  }

  await User.updateOne({ _id: user._id }, { $set: { lastLoginAt: new Date() } });
  res.json(await beneficiarySession(user, cardholder, { bypass: false }));
});

export default router;
