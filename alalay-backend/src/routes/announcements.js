import { Router } from 'express';
import { z } from 'zod';

import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import { Announcement, Cardholder } from '../models/index.js';
import { announcementView } from '../services/views.js';
import { notFound } from '../utils/httpError.js';
import { pagination } from './query.js';

const router = Router();

const listQuery = z.object({ ...pagination(50, 20) });

// Posting is done by the Web Portal; this API only reads.
router.get(
  '/',
  requireAuth('cardholder', 'companion'),
  validate({ query: listQuery }),
  async (req, res) => {
    const { page, limit } = req.valid.query;
    const cardholder = await Cardholder.findById(req.auth.cardholderId).select('cardType barangay');
    if (!cardholder) throw notFound('CARDHOLDER_NOT_FOUND', 'Card record not found.');

    const filter = {
      targetCardType: { $in: ['all', cardholder.cardType] },
      // `barangay: null` also matches documents without the field.
      $or: [{ barangay: null }, { barangay: cardholder.barangay }],
    };
    const [total, items] = await Promise.all([
      Announcement.countDocuments(filter),
      Announcement.find(filter)
        .sort({ createdAt: -1, _id: -1 })
        .skip((page - 1) * limit)
        .limit(limit),
    ]);
    res.json({ items: items.map(announcementView), page, limit, total });
  },
);

export default router;
