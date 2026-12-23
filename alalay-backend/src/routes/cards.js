import { Router } from 'express';

import { requireAuth } from '../middleware/auth.js';
import { Cardholder } from '../models/index.js';
import { weeklyBnpcUsage } from '../services/bnpcUsage.js';
import { cardState } from '../services/cardValidity.js';
import { notFound, unprocessable } from '../utils/httpError.js';
import { isValidIdNumber, maskIdNumber, normalizeIdNumber } from '../utils/idNumber.js';
import { businessDateString } from '../utils/week.js';

const router = Router();

router.use(requireAuth('establishment'));

/**
 * Card check. Always 200. Invalid results are returned to the cashier only:
 * nothing is stored, and the request logger redacts the ID from the URL.
 */
router.get('/verify/:idNumber', async (req, res) => {
  res.set('Cache-Control', 'no-store');
  const idNumber = normalizeIdNumber(req.params.idNumber);
  const invalid = (reason, extra = {}) =>
    res.json({ result: 'invalid', reason, maskedId: maskIdNumber(idNumber), ...extra });

  if (!isValidIdNumber(idNumber)) return invalid('unreadable');

  const cardholder = await Cardholder.findOne({ idNumber });
  const state = cardState(cardholder);
  if (state === 'expired') {
    return invalid('expired', { expiryDate: businessDateString(cardholder.expiryDate) });
  }
  if (state !== 'valid') return invalid(state); // notFound, inactive or revoked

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
      expiryDate: businessDateString(cardholder.expiryDate),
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
  if (cardState(cardholder) === 'expired') {
    throw unprocessable('CARD_EXPIRED', 'This card has expired.');
  }
  res.json({ maskedId: maskIdNumber(idNumber), ...(await weeklyBnpcUsage(cardholder._id)) });
});

export default router;
