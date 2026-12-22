import { rules } from '../config/rules.js';
import { Transaction } from '../models/Transaction.js';
import { businessPeriodRange } from '../utils/week.js';

/**
 * FR-08: true when one more transaction gives the card more than
 * `maxTransactions` in the current period (Asia/Manila), counting every
 * store. Only adds the `unusualFrequency` flag; it never blocks saving.
 */
export async function isUnusualFrequency(
  cardholderId,
  now = new Date(),
  {
    maxTransactions = rules.unusualFrequencyMaxTransactions,
    period = rules.unusualFrequencyPeriod,
  } = {},
) {
  const { start, end } = businessPeriodRange(period, now);
  const before = await Transaction.countDocuments({
    cardholderId,
    createdAt: { $gte: start, $lt: end },
  });
  return before + 1 > maxTransactions;
}
