import { Router } from 'express';
import { z } from 'zod';

import { requireAuth, requireOwnEstablishment } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { Establishment } from '../models/index.js';
import { establishmentView } from '../services/views.js';
import { notFound } from '../utils/httpError.js';

const router = Router();

const idParams = z.object({ id: z.string().regex(/^[a-f\d]{24}$/i, 'Not a valid id.') });

router.use(requireAuth('establishment'));
// Any id other than the token's establishment (including malformed ids) is 403.
router.use('/:id', requireOwnEstablishment);

router.get('/:id', validate({ params: idParams }), async (req, res) => {
  const est = await Establishment.findById(req.valid.params.id);
  if (!est) throw notFound('ESTABLISHMENT_NOT_FOUND', 'Establishment not found.');
  res.json({ establishment: establishmentView(est) });
});

export default router;
