import crypto from 'node:crypto';

import { Router } from 'express';
import { z } from 'zod';

import { env } from '../config/env.js';
import { rules } from '../config/rules.js';
import { validate } from '../middleware/validate.js';
import { Establishment } from '../models/index.js';
import { checkActivation } from '../services/activationCheck.js';
import { weeklyBnpcUsage } from '../services/bnpcUsage.js';
import { activateAccount } from '../services/cardholderAccount.js';
import { unusableHash, verifyAgainstDummy, verifySecret } from '../services/passwords.js';
import { signSessionToken } from '../services/tokens.js';
import { cardholderProfileView, establishmentView } from '../services/views.js';
import { unauthorized } from '../utils/httpError.js';

const router = Router();

const nonEmpty = (max) => z.string().trim().min(1).max(max);

const loginBody = z.object({
  username: nonEmpty(100),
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
    return await Establishment.create({
      name: `DEV ${username}`,
      branch: 'Development',
      branchCode: `DEV-${crypto.randomBytes(4).toString('hex').toUpperCase()}`,
      businessType: 'pharmacy',
      username: key,
      passwordHash: await unusableHash(),
    });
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
  res.json({
    ...session,
    authMode: env.allowBypassAuth ? 'bypass' : 'password',
    establishment: establishmentView(est),
  });
});

// ---------------------------------------------------------------------------
// Beneficiary App
// ---------------------------------------------------------------------------

// The ID number the app read from the QR code on the printed card.
const activationCheckBody = z.object({ idNumber: nonEmpty(40) });

const activationBody = activationCheckBody.extend({
  consent: z.literal(true, { message: 'The privacy notice must be accepted.' }),
  pin: z.string().regex(rules.pinPattern, 'Not a valid PIN.'),
});

/**
 * First step of activation, before the consent screen. Says only whether the
 * card can be used: no personal information is sent before consent.
 */
router.post('/activation/check', validate({ body: activationCheckBody }), async (req, res) => {
  await checkActivation(req.valid.body);
  res.status(204).end();
});

/**
 * Second step: records the consent, sets the PIN and signs in this phone.
 * The phone the account was used on before is signed out.
 */
router.post('/activation', validate({ body: activationBody }), async (req, res) => {
  const card = await checkActivation(req.valid.body);
  const { user, cardholder } = await activateAccount(card, req.valid.body.pin);
  res.status(201).json({
    ...signSessionToken({
      sub: user.id,
      role: user.role,
      cardholderId: cardholder.id,
      sid: user.sessionId,
    }),
    cardholder: cardholderProfileView(cardholder, await weeklyBnpcUsage(cardholder._id)),
  });
});

export default router;
