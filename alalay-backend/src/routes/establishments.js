import { Router } from 'express';
import { z } from 'zod';

import { rules } from '../config/rules.js';
import { requireAuth, requireOwnEstablishment, requirePinToken } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { Cashier, Establishment, cashierNameKey } from '../models/index.js';
import { verifySecret } from '../services/passwords.js';
import { signPinToken } from '../services/tokens.js';
import { cashierView, establishmentView } from '../services/views.js';
import { HttpError, conflict, notFound, unauthorized } from '../utils/httpError.js';

const router = Router();

const objectId = z.string().regex(/^[a-f\d]{24}$/i, 'Not a valid id.');
const idParams = z.object({ id: objectId });
const cashierParams = z.object({ id: objectId, cashierId: objectId });
const cashierBody = z.object({ name: z.string().trim().min(1).max(60) });
const pinBody = z.object({
  pin: z.string().regex(/^\d{4,6}$/, 'The PIN is 4 to 6 digits.'),
});

router.use(requireAuth('establishment'));
// Any id other than the token's establishment (including malformed ids) is 403.
router.use('/:id', requireOwnEstablishment);

router.get('/:id', validate({ params: idParams }), async (req, res) => {
  const est = await Establishment.findById(req.valid.params.id);
  if (!est) throw notFound('ESTABLISHMENT_NOT_FOUND', 'Establishment not found.');
  res.json({ establishment: establishmentView(est) });
});

function lockedError(lockedUntil, now) {
  return new HttpError(423, 'PIN_LOCKED', 'Too many wrong tries. Wait and try again.', {
    lockedUntil: lockedUntil.toISOString(),
    retryAfterSeconds: Math.max(1, Math.ceil((lockedUntil.getTime() - now.getTime()) / 1000)),
  });
}

router.post(
  '/:id/verify-pin',
  validate({ params: idParams, body: pinBody }),
  async (req, res) => {
    const { id } = req.valid.params;
    const now = new Date();
    const est = await Establishment.findById(id).select('+pinHash failedPinAttempts pinLockedUntil');
    if (!est) throw notFound('ESTABLISHMENT_NOT_FOUND', 'Establishment not found.');

    if (est.pinLockedUntil && est.pinLockedUntil > now) {
      res.set('Retry-After', String(Math.ceil((est.pinLockedUntil - now) / 1000)));
      throw lockedError(est.pinLockedUntil, now);
    }

    if (await verifySecret(req.valid.body.pin, est.pinHash)) {
      await Establishment.updateOne(
        { _id: est._id },
        { $set: { failedPinAttempts: 0 }, $unset: { pinLockedUntil: 1 } },
      );
      res.json({ valid: true, ...signPinToken(est.id) });
      return;
    }

    // Count atomically so parallel wrong tries cannot skip the lock.
    const updated = await Establishment.findOneAndUpdate(
      { _id: est._id },
      { $inc: { failedPinAttempts: 1 } },
      { returnDocument: 'after' },
    );
    if (updated.failedPinAttempts >= rules.pinMaxAttempts) {
      const lockedUntil = new Date(now.getTime() + rules.pinLockSeconds * 1000);
      await Establishment.updateOne(
        { _id: est._id },
        { $set: { failedPinAttempts: 0, pinLockedUntil: lockedUntil } },
      );
      res.set('Retry-After', String(rules.pinLockSeconds));
      throw lockedError(lockedUntil, now);
    }
    throw unauthorized('PIN_INVALID', 'Wrong PIN.', {
      attemptsRemaining: rules.pinMaxAttempts - updated.failedPinAttempts,
    });
  },
);

router.get('/:id/cashiers', validate({ params: idParams }), async (req, res) => {
  const cashiers = await Cashier.find({ establishmentId: req.valid.params.id, active: true }).sort({
    nameKey: 1,
  });
  res.json({ cashiers: cashiers.map(cashierView) });
});

// Q13: cashier-list edits (add, rename, remove) are assumed not to be
// audit-logged. If OSCA/PDAO require a log, record the change here.

async function assertNameFree(establishmentId, name, exceptId) {
  const clash = await Cashier.exists({
    establishmentId,
    nameKey: cashierNameKey(name),
    active: true,
    ...(exceptId ? { _id: { $ne: exceptId } } : {}),
  });
  if (clash) throw conflict('DUPLICATE_CASHIER', 'This name is already on the list.');
}

const duplicateAsConflict = (err) => {
  if (err?.code === 11000) throw conflict('DUPLICATE_CASHIER', 'This name is already on the list.');
  throw err;
};

router.post(
  '/:id/cashiers',
  requirePinToken,
  validate({ params: idParams, body: cashierBody }),
  async (req, res) => {
    const { id } = req.valid.params;
    await assertNameFree(id, req.valid.body.name);
    const cashier = await Cashier.create({ establishmentId: id, name: req.valid.body.name }).catch(
      duplicateAsConflict,
    );
    res.status(201).json({ cashier: cashierView(cashier) });
  },
);

router.patch(
  '/:id/cashiers/:cashierId',
  requirePinToken,
  validate({ params: cashierParams, body: cashierBody }),
  async (req, res) => {
    const { id, cashierId } = req.valid.params;
    const cashier = await Cashier.findOne({ _id: cashierId, establishmentId: id, active: true });
    if (!cashier) throw notFound('CASHIER_NOT_FOUND', 'Cashier not found.');
    await assertNameFree(id, req.valid.body.name, cashier._id);
    cashier.name = req.valid.body.name;
    await cashier.save().catch(duplicateAsConflict);
    res.json({ cashier: cashierView(cashier) });
  },
);

router.delete(
  '/:id/cashiers/:cashierId',
  requirePinToken,
  validate({ params: cashierParams }),
  async (req, res) => {
    const { id, cashierId } = req.valid.params;
    const result = await Cashier.updateOne(
      { _id: cashierId, establishmentId: id, active: true },
      { $set: { active: false } },
    );
    if (result.matchedCount === 0) throw notFound('CASHIER_NOT_FOUND', 'Cashier not found.');
    res.status(204).end();
  },
);

export default router;
