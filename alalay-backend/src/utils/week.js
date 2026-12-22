import { rules } from '../config/rules.js';

const MINUTE_MS = 60_000;
const DAY_MS = 24 * 60 * MINUTE_MS;

/**
 * The business week containing `date`, as UTC instants.
 * With the defaults: Monday 00:00 to the next Monday 00:00, Asia/Manila.
 */
export function businessWeekRange(
  date = new Date(),
  { weekStartsOn = rules.weekStartsOn, offsetMinutes = rules.businessTzOffsetMinutes } = {},
) {
  const offsetMs = offsetMinutes * MINUTE_MS;
  // Shift so the UTC fields read as local (Manila) wall-clock values.
  const local = new Date(date.getTime() + offsetMs);
  const daysSinceStart = (local.getUTCDay() - weekStartsOn + 7) % 7;
  const localMidnight = Date.UTC(
    local.getUTCFullYear(),
    local.getUTCMonth(),
    local.getUTCDate() - daysSinceStart,
  );
  const weekStart = new Date(localMidnight - offsetMs);
  const weekEnd = new Date(weekStart.getTime() + 7 * DAY_MS);
  return { weekStart, weekEnd };
}

/** The business (Manila) calendar day containing `date`: 00:00 to the next 00:00. */
export function businessDayRange(
  date = new Date(),
  { offsetMinutes = rules.businessTzOffsetMinutes } = {},
) {
  const offsetMs = offsetMinutes * MINUTE_MS;
  const local = new Date(date.getTime() + offsetMs);
  const start = new Date(
    Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate()) - offsetMs,
  );
  return { start, end: new Date(start.getTime() + DAY_MS) };
}

/** The business (Manila) calendar month containing `date`. */
export function businessMonthRange(
  date = new Date(),
  { offsetMinutes = rules.businessTzOffsetMinutes } = {},
) {
  const offsetMs = offsetMinutes * MINUTE_MS;
  const local = new Date(date.getTime() + offsetMs);
  const year = local.getUTCFullYear();
  const month = local.getUTCMonth();
  return {
    start: new Date(Date.UTC(year, month, 1) - offsetMs),
    end: new Date(Date.UTC(year, month + 1, 1) - offsetMs),
  };
}

/** The `day`, `week` or `month` containing `date`, in business time, as `{ start, end }`. */
export function businessPeriodRange(period, date = new Date(), options = {}) {
  switch (period) {
    case 'day':
      return businessDayRange(date, options);
    case 'week': {
      const { weekStart, weekEnd } = businessWeekRange(date, options);
      return { start: weekStart, end: weekEnd };
    }
    case 'month':
      return businessMonthRange(date, options);
    default:
      throw new RangeError(`Unknown period: ${period}`);
  }
}

/**
 * The business (Manila) calendar date of `date`, as UTC midnight. A date-only
 * value stored at UTC midnight or at Manila midnight gives the same day.
 */
export function toBusinessDateOnly(date, offsetMinutes = rules.businessTzOffsetMinutes) {
  const local = new Date(date.getTime() + offsetMinutes * MINUTE_MS);
  return new Date(Date.UTC(local.getUTCFullYear(), local.getUTCMonth(), local.getUTCDate()));
}

/** `YYYY-MM-DD` of the business (Manila) calendar date, or null when there is no date. */
export function businessDateString(date, offsetMinutes = rules.businessTzOffsetMinutes) {
  if (!(date instanceof Date) || Number.isNaN(date.getTime())) return null;
  return toBusinessDateOnly(date, offsetMinutes).toISOString().slice(0, 10);
}

/** Two-digit year of `date` in business time, e.g. `"26"`. */
export function businessYear2(date = new Date(), offsetMinutes = rules.businessTzOffsetMinutes) {
  const local = new Date(date.getTime() + offsetMinutes * MINUTE_MS);
  return String(local.getUTCFullYear() % 100).padStart(2, '0');
}

/**
 * Parses `YYYY-MM-DD` into a Date at UTC midnight. Returns null for anything
 * else, including impossible dates such as `2026-02-30`.
 */
export function parseDateOnly(value) {
  if (typeof value !== 'string') return null;
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value.trim());
  if (!match) return null;
  const [year, month, day] = match.slice(1).map(Number);
  const date = new Date(Date.UTC(year, month - 1, day));
  if (
    date.getUTCFullYear() !== year ||
    date.getUTCMonth() !== month - 1 ||
    date.getUTCDate() !== day
  ) {
    return null;
  }
  return date;
}

/**
 * Parses a `from` / `to` query value into a UTC instant.
 * - `YYYY-MM-DD` is a business-time (Manila) day: `from` = its start,
 *   `to` = the start of the next day (so the whole day is included).
 * - A full ISO date-time is used as given.
 * Returns null when the value cannot be read.
 */
export function parseQueryDate(
  value,
  { bound = 'from', offsetMinutes = rules.businessTzOffsetMinutes } = {},
) {
  const dateOnly = parseDateOnly(value);
  if (dateOnly) {
    const startOfLocalDay = dateOnly.getTime() - offsetMinutes * MINUTE_MS;
    return new Date(bound === 'to' ? startOfLocalDay + DAY_MS : startOfLocalDay);
  }
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}T/.test(value)) return null;
  const date = new Date(value);
  return Number.isNaN(date.getTime()) ? null : date;
}

/** Truncates a Date to UTC midnight (for date-only fields). */
export function toDateOnly(date) {
  return new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()));
}
