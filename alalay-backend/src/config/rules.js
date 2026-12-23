import { readBool, readInt, readString } from './env.js';

/**
 * Business rules in one place. Pending laws change these values, not code.
 * Every rule can be overridden by an environment variable.
 */
const DEFAULT_ID_NUMBER_PATTERN = '^(SC|PWD)-[A-Z0-9]{4}-\\d{4}-\\d{4}$';

const pinLength = readInt('CARDHOLDER_PIN_LENGTH', 6, { min: 4, max: 12 });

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

  /** Characters left visible when an ID number is masked. */
  maskVisibleChars: 3,

  // PIN of the Beneficiary App.
  /** Digits only. The length (6) is a SAMPLE value, the same as AppConfig.pinLength in the app. */
  pinPattern: new RegExp(`^\\d{${pinLength}}$`),
  /** The app asks for the PIN again after this many days. */
  pinValidDays: readInt('CARDHOLDER_PIN_VALID_DAYS', 7, { min: 1 }),
  /** Wrong tries in a row before the PIN is locked ... */
  pinMaxAttempts: readInt('CARDHOLDER_PIN_MAX_ATTEMPTS', 5, { min: 1 }),
  /** ... for this long. */
  pinLockSeconds: readInt('CARDHOLDER_PIN_LOCK_SECONDS', 900, { min: 1 }),
});
