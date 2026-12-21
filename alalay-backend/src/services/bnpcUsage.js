import mongoose from 'mongoose';

import { rules } from '../config/rules.js';
import { Transaction } from '../models/Transaction.js';
import { businessWeekRange } from '../utils/week.js';

/**
 * BNPC (5%) discount used by a cardholder in the current business week.
 * Only `five` transactions count; `mixed` receipts are already needsReview
 * and are checked by a reviewer. No carry-over between weeks.
 */
export async function weeklyBnpcUsage(cardholderId, now = new Date()) {
  const { weekStart, weekEnd } = businessWeekRange(now);
  const [row] = await Transaction.aggregate([
    {
      $match: {
        cardholderId: new mongoose.Types.ObjectId(String(cardholderId)),
        discountType: 'five',
        createdAt: { $gte: weekStart, $lt: weekEnd },
      },
    },
    {
      $group: {
        _id: null,
        usedCentavos: { $sum: '$discountCentavos' },
        transactionCount: { $sum: 1 },
      },
    },
  ]);

  const usedCentavos = row?.usedCentavos ?? 0;
  const capCentavos = rules.bnpcWeeklyCapDiscountCentavos;
  return {
    weekStart: weekStart.toISOString(),
    weekEnd: weekEnd.toISOString(),
    usedCentavos,
    capCentavos,
    remainingCentavos: Math.max(0, capCentavos - usedCentavos),
    transactionCount: row?.transactionCount ?? 0,
  };
}

/** True when adding `newCentavos` goes past the weekly cap. */
export function exceedsWeeklyCap(usedCentavos, newCentavos) {
  return newCentavos > 0 && usedCentavos + newCentavos > rules.bnpcWeeklyCapDiscountCentavos;
}
