import crypto from 'node:crypto';

import bcrypt from 'bcryptjs';

import { env } from '../config/env.js';

/** bcrypt hash of a password or PIN. */
export function hashSecret(plain) {
  return bcrypt.hash(String(plain), env.bcryptCost);
}

export function verifySecret(plain, hash) {
  if (typeof hash !== 'string' || hash === '') return Promise.resolve(false);
  return bcrypt.compare(String(plain), hash);
}

let dummyHashPromise;

/**
 * Burns the same time as a real comparison when the account does not exist,
 * so response times do not reveal which usernames or ID numbers are known.
 */
export async function verifyAgainstDummy(plain) {
  dummyHashPromise ??= hashSecret(crypto.randomBytes(24).toString('hex'));
  await bcrypt.compare(String(plain), await dummyHashPromise);
  return false;
}

/** A hash nobody knows the input of: the account cannot be signed into. */
export function unusableHash() {
  return hashSecret(crypto.randomBytes(32).toString('hex'));
}
