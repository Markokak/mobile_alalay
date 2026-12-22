import { Router } from 'express';
import { z } from 'zod';

import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { Cardholder, MAX_FCM_TOKENS, Transaction, User } from '../models/index.js';
import { weeklyBnpcUsage } from '../services/bnpcUsage.js';
import { beneficiaryTransactionView, cardholderProfileView } from '../services/views.js';
import { notFound } from '../utils/httpError.js';
import { createdAtRange, dateBound, pagination } from './query.js';

const router = Router();

// Companions are read-only: GET routes only.
const readers = requireAuth('cardholder', 'companion');

async function ownCardholder(req) {
  const cardholder = await Cardholder.findById(req.auth.cardholderId);
  if (!cardholder) throw notFound('CARDHOLDER_NOT_FOUND', 'Card record not found.');
  return cardholder;
}

router.get('/profile', readers, async (req, res) => {
  const cardholder = await ownCardholder(req);
  res.json({
    role: req.auth.role,
    cardholder: cardholderProfileView(cardholder, await weeklyBnpcUsage(cardholder._id)),
  });
});

router.get('/bnpc-usage', readers, async (req, res) => {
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
router.get('/card-qr', readers, async (req, res) => {
  const cardholder = await ownCardholder(req);
  res.set('Cache-Control', 'no-store');
  res.json({ qrPayload: cardholder.qrPayload || cardholder.idNumber });
});

const listQuery = z.object({
  from: dateBound('from'),
  to: dateBound('to'),
  ...pagination(100, 20),
});

router.get('/transactions', readers, validate({ query: listQuery }), async (req, res) => {
  const { from, to, page, limit } = req.valid.query;
  const filter = { cardholderId: req.auth.cardholderId };
  const range = createdAtRange(from, to);
  if (range) filter.createdAt = range;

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

const deviceBody = z.object({ fcmToken: z.string().trim().min(1).max(4096) });

router.post(
  '/devices',
  requireAuth('cardholder'),
  validate({ body: deviceBody }),
  async (req, res) => {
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
  },
);

export default router;
