import mongoose from 'mongoose';

import { rules } from '../config/rules.js';
import { Transaction } from '../models/Transaction.js';
import { businessWeekRange } from '../utils/week.js';

/**
 * BNPC (5%) discount used by a cardholder in the current business week.
 * Only `five` transactions count. A receipt that needs review counts once
 * staff have confirmed it (`receiptStatus: 'ok'`). `mixed` receipts do not
 * count: their 5% part is not stored. No carry-over between weeks.
 */
export async function weeklyBnpcUsage(cardholderId, now = new Date()) {
  const { weekStart, weekEnd } = businessWeekRange(now);
  const [row] = await Transaction.aggregate([
    {
      $match: {
        cardholderId: new mongoose.Types.ObjectId(String(cardholderId)),
        discountType: 'five',
        receiptStatus: 'ok',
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
