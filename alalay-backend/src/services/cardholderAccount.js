import crypto from 'node:crypto';

import { rules } from '../config/rules.js';
import { Cardholder, User } from '../models/index.js';
import { HttpError, forbidden, unauthorized } from '../utils/httpError.js';
import { hashSecret, verifySecret } from './passwords.js';

const DAY_MS = 24 * 60 * 60 * 1000;

const sessionEnded = () =>
  unauthorized('TOKEN_INVALID', 'Your session has ended. Activate the app again.');

/**
 * Records the consent, sets the PIN and signs in this phone. An account that
 * already exists gets the new PIN, and the phone it was used on is signed out
 * (`sessionId` changes). Call `checkActivation` first.
 */
export async function activateAccount(card, pin, now = new Date()) {
  const user = await User.findOneAndUpdate(
    { cardholderId: card._id, role: 'cardholder' },
    {
      $set: {
        consentAt: now,
        pinHash: await hashSecret(pin),
        pinVerifiedAt: now,
        failedPinAttempts: 0,
        sessionId: crypto.randomUUID(),
        lastLoginAt: now,
        fcmTokens: [], // the phone before this one gets no more notifications
      },
      $unset: { pinLockedUntil: 1 },
    },
    { upsert: true, returnDocument: 'after', runValidators: true },
  ).select('+sessionId');

  // First activation, or the account linked before no longer exists.
  await Cardholder.updateOne(
    { _id: card._id, userId: { $ne: user._id } },
    { $set: { userId: user._id, claimedAt: now } },
  );
  return { user, cardholder: await Cardholder.findById(card._id) };
}

/**
 * The account behind a cardholder's token. Throws when the office deactivated
 * it or when it was activated on another phone since.
 */
export async function signedInAccount({ sub, sid }) {
  const user = await User.findById(sub).select('+sessionId');
  if (!user || !sid) throw sessionEnded();
  if (user.status !== 'active') {
    throw unauthorized('ACCOUNT_DEACTIVATED', 'The office deactivated this account.');
  }
  if (sid !== user.sessionId) {
    throw unauthorized('SIGNED_OUT_OTHER_PHONE', 'This account was activated on another phone.');
  }
  return user;
}

/** Throws when the PIN was last entered 7 or more days ago. */
export function assertPinEntered(user, now = new Date()) {
  const dueAt = (user.pinVerifiedAt?.getTime() ?? 0) + rules.pinValidDays * DAY_MS;
  if (dueAt <= now.getTime()) throw forbidden('PIN_REQUIRED', 'Enter your PIN to continue.');
}

const pinLocked = (until, now) =>
  new HttpError(423, 'PIN_LOCKED', 'Too many wrong tries. Wait and try again.', {
    lockedUntil: until.toISOString(),
    retryAfterSeconds: Math.max(1, Math.ceil((until.getTime() - now.getTime()) / 1000)),
  });

/** Throws unless the PIN is right. Too many wrong tries lock it. */
export async function enterPin(userId, pin, now = new Date()) {
  // The try is counted before the PIN is compared, so tries sent at the same
  // time cannot get past the limit.
  const user = await User.findOneAndUpdate(
    { _id: userId, $or: [{ pinLockedUntil: null }, { pinLockedUntil: { $lte: now } }] },
    { $inc: { failedPinAttempts: 1 } },
    { returnDocument: 'after' },
  ).select('+pinHash');
  if (!user) {
    const locked = await User.findById(userId);
    if (!locked) throw sessionEnded();
    throw pinLocked(locked.pinLockedUntil ?? now, now);
  }

  const tries = user.failedPinAttempts;
  if (tries <= rules.pinMaxAttempts && (await verifySecret(pin, user.pinHash))) {
    await User.updateOne(
      { _id: userId },
      { $set: { pinVerifiedAt: now, failedPinAttempts: 0 }, $unset: { pinLockedUntil: 1 } },
    );
    return;
  }
  if (tries < rules.pinMaxAttempts) {
    throw unauthorized('PIN_INVALID', 'Wrong PIN.', {
      attemptsRemaining: rules.pinMaxAttempts - tries,
    });
  }
  const until = new Date(now.getTime() + rules.pinLockSeconds * 1000);
  await User.updateOne(
    { _id: userId },
    { $set: { failedPinAttempts: 0, pinLockedUntil: until } },
  );
  throw pinLocked(until, now);
}
