import { readBool, readChoice, readInt, readString } from './env.js';

export const FREQUENCY_PERIODS = ['day', 'week', 'month'];

/**
 * Business rules in one place. Pending laws change these values, not code.
 * Every rule can be overridden by an environment variable.
 */
const DEFAULT_ID_NUMBER_PATTERN = '^(SC|PWD)-[A-Z0-9]{4}-\\d{4}-\\d{4}$';

export const rules = Object.freeze({
  /** OPEN: format of SC / PWD ID numbers, matched against the uppercase value. */
  idNumberPattern: new RegExp(readString('ID_NUMBER_PATTERN', DEFAULT_ID_NUMBER_PATTERN)),

  /** SC / PWD discount (RA 9994, RA 7277 as amended). Informational. */
  discountRateSpecial: 0.2,
  /** BNPC discount (JAO 24-02). Informational. */
  discountRateBnpc: 0.05,

  /** JAO 24-02: ₱125.00 of BNPC discount per week ... */
  bnpcWeeklyCapDiscountCentavos: readInt('BNPC_WEEKLY_CAP_DISCOUNT_CENTAVOS', 12_500, { min: 0 }),
  /** ... on up to ₱2,500.00 of purchases. */
  bnpcWeeklyCapPurchasesCentavos: readInt('BNPC_WEEKLY_CAP_PURCHASES_CENTAVOS', 250_000, { min: 0 }),
  /** Unused cap is not carried to the next week. */
  bnpcCarryOver: readBool('BNPC_CARRY_OVER', false),

  /** First day of the business week: 0 = Sunday ... 6 = Saturday. */
  weekStartsOn: readInt('WEEK_STARTS_ON', 1, { min: 0, max: 6 }),
  /** Asia/Manila is UTC+8 with no daylight saving time. */
  businessTzOffsetMinutes: readInt('BUSINESS_TZ_OFFSET_MINUTES', 480, { min: -720, max: 840 }),

  /**
   * FR-08 unusual frequency: a transaction is saved with the flag
   * `unusualFrequency` when the card has more than this many transactions in
   * one period, the new one included. The flag never blocks saving.
   * SAMPLE default (more than 3 in one Manila calendar day): OSCA/PDAO will
   * set the real value.
   */
  unusualFrequencyMaxTransactions: readInt('UNUSUAL_FREQUENCY_MAX_TRANSACTIONS', 3, {
    min: 1,
    max: 1000,
  }),
  /**
   * Period for that count, in business time (Asia/Manila): `day` (calendar
   * day), `week` (the business week used for BNPC) or `month` (calendar month).
   */
  unusualFrequencyPeriod: readChoice('UNUSUAL_FREQUENCY_PERIOD', 'day', FREQUENCY_PERIODS),

  pinMinLength: 4,
  pinMaxLength: 6,
  pinMaxAttempts: readInt('PIN_MAX_ATTEMPTS', 5, { min: 1, max: 20 }),
  pinLockSeconds: readInt('PIN_LOCK_SECONDS', 30, { min: 1, max: 86_400 }),

  /** Characters left visible when an ID number is masked. */
  maskVisibleChars: 3,
});
