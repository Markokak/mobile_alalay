import { rules } from '../config/rules.js';
import { toBusinessDateOnly } from '../utils/week.js';

const MINUTE_MS = 60_000;
const DAY_MS = 24 * 60 * MINUTE_MS;

/**
 * First instant at which a card with this expiry date is no longer valid: the
 * end of the expiry date in business time (Asia/Manila). The stored value is
 * read as a Manila calendar date. Returns null when there is no expiry date
 * (some PWD IDs are valid for life).
 */
export function cardValidUntil(expiryDate, offsetMinutes = rules.businessTzOffsetMinutes) {
  if (!(expiryDate instanceof Date) || Number.isNaN(expiryDate.getTime())) return null;
  const day = toBusinessDateOnly(expiryDate, offsetMinutes); // UTC midnight of the Manila date
  return new Date(day.getTime() + DAY_MS - offsetMinutes * MINUTE_MS);
}

/** True once the expiry date has passed in Asia/Manila. A card without one never expires. */
export function isCardExpired(expiryDate, now = new Date()) {
  const until = cardValidUntil(expiryDate);
  return until !== null && now.getTime() >= until.getTime();
}

/**
 * State used by the card check and by saving:
 * `notFound`, `revoked`, `inactive`, `expired` or `valid` (checked in that order).
 */
export function cardState(cardholder, now = new Date()) {
  if (!cardholder) return 'notFound';
  if (cardholder.status === 'revoked') return 'revoked';
  if (cardholder.status !== 'active') return 'inactive';
  if (isCardExpired(cardholder.expiryDate, now)) return 'expired';
  return 'valid';
}
