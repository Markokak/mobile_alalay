import { Router } from 'express';

import { requireAuth } from '../middleware/auth.js';
import { Cardholder } from '../models/index.js';
import { weeklyBnpcUsage } from '../services/bnpcUsage.js';
import { notFound } from '../utils/httpError.js';
import { isValidIdNumber, maskIdNumber, normalizeIdNumber } from '../utils/idNumber.js';

const router = Router();

router.use(requireAuth('establishment'));

/**
 * Card check. Always 200. Invalid results are returned to the cashier only:
 * nothing is stored, and the request logger redacts the ID from the URL.
 */
router.get('/verify/:idNumber', async (req, res) => {
  res.set('Cache-Control', 'no-store');
  const idNumber = normalizeIdNumber(req.params.idNumber);
  const invalid = (reason) => res.json({ result: 'invalid', reason, maskedId: maskIdNumber(idNumber) });

  if (!isValidIdNumber(idNumber)) return invalid('unreadable');

  const cardholder = await Cardholder.findOne({ idNumber });
  if (!cardholder) return invalid('notFound');
  if (cardholder.status !== 'active') return invalid('inactive');

  const usage = await weeklyBnpcUsage(cardholder._id);
  return res.json({
    result: 'valid',
    cardholder: {
      // The cashier already holds the card; the raw ID is returned only here.
      idNumber: cardholder.idNumber,
      cardType: cardholder.cardType,
      displayName: cardholder.displayName,
      barangay: cardholder.barangay,
      status: cardholder.status,
      currentWeekBnpcDiscountCentavos: usage.usedCentavos,
      bnpcWeeklyCapCentavos: usage.capCentavos,
    },
  });
});

router.get('/:idNumber/bnpc-usage', async (req, res) => {
  res.set('Cache-Control', 'no-store');
  const idNumber = normalizeIdNumber(req.params.idNumber);
  const cardholder = isValidIdNumber(idNumber)
    ? await Cardholder.findOne({ idNumber, status: 'active' })
    : null;
  if (!cardholder) throw notFound('CARD_NOT_FOUND', 'No active card with this number.');
  res.json({ maskedId: maskIdNumber(idNumber), ...(await weeklyBnpcUsage(cardholder._id)) });
});

export default router;
