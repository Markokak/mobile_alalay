import { Router } from 'express';
import mongoose from 'mongoose';
import { z } from 'zod';

import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import {
  BUSINESS_TYPES,
  Cardholder,
  DISCOUNT_TYPES,
  Establishment,
  MAX_FCM_TOKENS,
  Transaction,
  User,
} from '../models/index.js';
import { weeklyBnpcUsage } from '../services/bnpcUsage.js';
import { UNCONFIRMED_VALUES } from '../services/receiptValues.js';
import {
  beneficiaryTransactionView,
  cardholderProfileView,
  participatingEstablishmentView,
} from '../services/views.js';
import { escapeRegex } from '../utils/escapeRegex.js';
import { notFound } from '../utils/httpError.js';
import { createdAtRange, dateBound, pagination } from './query.js';

const router = Router();

// Cardholder accounts only. An expired card still signs in and reads its
// profile, history and savings; only the card check and saving refuse it.
router.use(requireAuth('cardholder'));

async function ownCardholder(req) {
  const cardholder = await Cardholder.findById(req.auth.cardholderId);
  if (!cardholder) throw notFound('CARDHOLDER_NOT_FOUND', 'Card record not found.');
  return cardholder;
}

router.get('/profile', async (req, res) => {
  const cardholder = await ownCardholder(req);
  res.json({
    role: req.auth.role,
    cardholder: cardholderProfileView(cardholder, await weeklyBnpcUsage(cardholder._id)),
  });
});

router.get('/bnpc-usage', async (req, res) => {
  const cardholder = await ownCardholder(req);
  res.set('Cache-Control', 'no-store');
  res.json(await weeklyBnpcUsage(cardholder._id));
});

/**
 * Text for the cardholder's own QR code (`qrPayload`, the ID number unless
 * the registry set another value). The only beneficiary response with the
 * unmasked value: it is the holder's own card, and the cashier app reads it
 * from the QR to run the card check. Not cached; no ID in the URL.
 */
router.get('/card-qr', async (req, res) => {
  const cardholder = await ownCardholder(req);
  res.set('Cache-Control', 'no-store');
  res.json({ qrPayload: cardholder.qrPayload || cardholder.idNumber });
});

const listQuery = z.object({
  from: dateBound('from'),
  to: dateBound('to'),
  discountType: z.enum(DISCOUNT_TYPES).optional(),
  // Type of the store where the transaction was made.
  businessType: z.enum(BUSINESS_TYPES).optional(),
  ...pagination(100, 20),
});

router.get('/transactions', validate({ query: listQuery }), async (req, res) => {
  const { from, to, discountType, businessType, page, limit } = req.valid.query;
  const filter = { cardholderId: req.auth.cardholderId };
  const range = createdAtRange(from, to);
  if (range) filter.createdAt = range;
  if (discountType) {
    filter.discountType = discountType;
    filter.$nor = [UNCONFIRMED_VALUES]; // their type is not known yet
  }
  if (businessType) {
    // Any store status: history keeps transactions from suspended stores.
    filter.establishmentId = { $in: await Establishment.distinct('_id', { businessType }) };
  }

  const [total, items] = await Promise.all([
    Transaction.countDocuments(filter),
    Transaction.find(filter)
      .sort({ createdAt: -1, _id: -1 })
      .skip((page - 1) * limit)
      .limit(limit)
      .populate('establishmentId', 'name branch businessType'),
  ]);
  res.json({ items: items.map(beneficiaryTransactionView), page, limit, total });
});

const summaryQuery = z.object({ from: dateBound('from'), to: dateBound('to') });

/**
 * Savings of the signed-in cardholder: total discount, number of transactions,
 * and both per discount type. A mixed receipt counts too. Receipts whose
 * discount is not known yet (unclear, or reported wrong by the cashier) are
 * left out until they are reviewed: `withoutAmountCount` says how many.
 */
router.get('/savings-summary', validate({ query: summaryQuery }), async (req, res) => {
  const { from, to } = req.valid.query;
  const match = { cardholderId: new mongoose.Types.ObjectId(String(req.auth.cardholderId)) };
  const range = createdAtRange(from, to);
  if (range) match.createdAt = range;

  const [{ counted, all }] = await Transaction.aggregate([
    { $match: match },
    {
      $facet: {
        counted: [
          {
            $match: {
              discountType: { $in: DISCOUNT_TYPES },
              discountCentavos: { $type: 'number' },
              $nor: [UNCONFIRMED_VALUES],
            },
          },
          {
            $group: {
              _id: '$discountType',
              discountCentavos: { $sum: '$discountCentavos' },
              transactionCount: { $sum: 1 },
            },
          },
        ],
        all: [{ $count: 'count' }],
      },
    },
  ]);

  const byDiscountType = Object.fromEntries(
    DISCOUNT_TYPES.map((type) => [type, { discountCentavos: 0, transactionCount: 0 }]),
  );
  for (const row of counted) {
    byDiscountType[row._id] = {
      discountCentavos: row.discountCentavos,
      transactionCount: row.transactionCount,
    };
  }
  const types = Object.values(byDiscountType);
  const transactionCount = types.reduce((sum, t) => sum + t.transactionCount, 0);
  res.json({
    totalDiscountCentavos: types.reduce((sum, t) => sum + t.discountCentavos, 0),
    transactionCount,
    withoutAmountCount: (all[0]?.count ?? 0) - transactionCount,
    byDiscountType,
  });
});

const establishmentsQuery = z.object({
  // Part of the store name, any case.
  q: z.string().trim().max(100).optional(),
  businessType: z.enum(BUSINESS_TYPES).optional(),
  ...pagination(100, 20),
});

/** Participating stores: active only, sorted by name. Name, branch and type only. */
router.get('/establishments', validate({ query: establishmentsQuery }), async (req, res) => {
  const { q, businessType, page, limit } = req.valid.query;
  const filter = { status: 'active' };
  if (businessType) filter.businessType = businessType;
  if (q) filter.name = new RegExp(escapeRegex(q), 'i');

  const [total, items] = await Promise.all([
    Establishment.countDocuments(filter),
    Establishment.find(filter)
      .select('name branch businessType')
      .collation({ locale: 'en', strength: 2 })
      .sort({ name: 1, branch: 1, _id: 1 })
      .skip((page - 1) * limit)
      .limit(limit)
      .lean(),
  ]);
  res.json({ items: items.map(participatingEstablishmentView), page, limit, total });
});

const deviceBody = z.object({ fcmToken: z.string().trim().min(1).max(4096) });

router.post('/devices', validate({ body: deviceBody }), async (req, res) => {
  const { fcmToken } = req.valid.body;
  const userId = req.auth.sub;
  // Move the token to the front and keep the most recent five.
  await User.updateOne({ _id: userId }, { $pull: { fcmTokens: fcmToken } });
  const result = await User.updateOne(
    { _id: userId },
    { $push: { fcmTokens: { $each: [fcmToken], $position: 0, $slice: MAX_FCM_TOKENS } } },
  );
  if (result.matchedCount === 0) throw notFound('USER_NOT_FOUND', 'Account not found.');
  res.status(204).end();
});

export default router;
