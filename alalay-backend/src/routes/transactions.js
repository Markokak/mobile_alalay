import { pipeline } from 'node:stream/promises';

import { Router } from 'express';
import multer from 'multer';
import { z } from 'zod';

import { env } from '../config/env.js';
import { requireAuth } from '../middleware/auth.js';
import { validate } from '../middleware/validate.js';
import {
  Cardholder,
  Cashier,
  DISCOUNT_TYPES,
  REFERENCE_PATTERN,
  Transaction,
  cashierNameKey,
} from '../models/index.js';
import { exceedsWeeklyCap, weeklyBnpcUsage } from '../services/bnpcUsage.js';
import { cardState } from '../services/cardValidity.js';
import { detectImageType, openReceiptImage, saveReceiptImage } from '../services/receiptImages.js';
import { nextReference } from '../services/reference.js';
import { isUnusualFrequency } from '../services/unusualFrequency.js';
import { establishmentTransactionView } from '../services/views.js';
import { escapeRegex } from '../utils/escapeRegex.js';
import { HttpError, badRequest, conflict, notFound, unprocessable } from '../utils/httpError.js';
import { isValidIdNumber, normalizeIdNumber } from '../utils/idNumber.js';
import { createdAtRange, dateBound, pagination } from './query.js';

const router = Router();

const CARDHOLDER_FIELDS = 'idNumber displayName';
const centavos = z.number().int('Use whole centavos.').nonnegative();

const createBody = z
  .object({
    idNumber: z.string().trim().min(1).max(40),
    cashierName: z.string().trim().min(1).max(60),
    totalCentavos: centavos,
    discountCentavos: centavos,
    discountType: z.enum(DISCOUNT_TYPES),
    itemCategories: z.array(z.string().trim().min(1).max(40)).max(20).default([]),
    cashierCorrected: z.boolean().default(false),
    receiptStatus: z.enum(['ok', 'needsReview']).optional(),
    receiptNumber: z.string().trim().min(1).max(64).optional(),
    // Optional until the cashier app sends it: one new UUID per save,
    // repeated unchanged on retries of that save.
    clientRequestId: z.uuid().optional(),
  })
  .refine((b) => b.discountCentavos <= b.totalCentavos, {
    message: 'discountCentavos cannot be more than totalCentavos.',
    path: ['discountCentavos'],
  });

const listQuery = z.object({
  from: dateBound('from'),
  to: dateBound('to'),
  cardType: z.enum(['sc', 'pwd']).optional(),
  receiptStatus: z.enum(['ok', 'needsReview']).optional(),
  q: z.string().trim().max(100).optional(),
  ...pagination(200, 50),
});

const referenceParams = z.object({
  reference: z.string().regex(REFERENCE_PATTERN, 'Not a valid reference.'),
});

const establishmentOnly = requireAuth('establishment');

// ---------------------------------------------------------------------------
// Create
// ---------------------------------------------------------------------------

const isClientRequestClash = (err) =>
  err?.code === 11000 && Object.hasOwn(err.keyPattern ?? {}, 'clientRequestId');

/** A repeat of a save that already went through: 200 with the saved transaction. */
async function sendAlreadySaved(res, tx) {
  const bnpcWeek = await weeklyBnpcUsage(tx.cardholderId);
  await tx.populate('cardholderId', CARDHOLDER_FIELDS);
  res.set('Idempotent-Replayed', 'true');
  res.status(200).json({ transaction: establishmentTransactionView(tx), bnpcWeek });
}

router.post('/', establishmentOnly, validate({ body: createBody }), async (req, res) => {
  const body = req.valid.body;
  const establishmentId = req.auth.establishmentId;
  const clientRequestId = body.clientRequestId?.toLowerCase();

  // Checked first: if the first try was saved, a retry gets that transaction
  // back even when the card or the cashier list changed in between.
  if (clientRequestId) {
    const saved = await Transaction.findOne({ establishmentId, clientRequestId });
    if (saved) return sendAlreadySaved(res, saved);
  }

  // Re-check the card: only valid cards produce transactions.
  const idNumber = normalizeIdNumber(body.idNumber);
  const cardholder = isValidIdNumber(idNumber) ? await Cardholder.findOne({ idNumber }) : null;
  const state = cardState(cardholder);
  if (state === 'expired') {
    throw unprocessable('CARD_EXPIRED', 'The card has expired. Nothing was saved.');
  }
  if (state !== 'valid') {
    throw unprocessable('CARD_NOT_VALID', 'The card is not valid. Nothing was saved.');
  }

  const cashier = await Cashier.findOne({
    establishmentId,
    nameKey: cashierNameKey(body.cashierName),
    active: true,
  });
  if (!cashier) {
    throw unprocessable('UNKNOWN_CASHIER', 'This cashier is not on the store cashier list.');
  }

  // The client can raise needsReview but never lower it.
  const receiptStatus =
    body.discountType === 'mixed' || body.receiptStatus === 'needsReview' ? 'needsReview' : 'ok';

  let receiptNumber;
  if (env.enableDuplicateReceiptCheck && body.receiptNumber) {
    receiptNumber = body.receiptNumber.toUpperCase();
    if (await Transaction.exists({ establishmentId, receiptNumber })) {
      throw conflict('DUPLICATE_RECEIPT', 'This receipt number was already recorded at this store.');
    }
  }

  // Flags are for the Web Portal reviewers. They never block saving.
  const flags = [];
  if (body.discountType === 'five') {
    const before = await weeklyBnpcUsage(cardholder._id);
    if (exceedsWeeklyCap(before.usedCentavos, body.discountCentavos)) {
      flags.push('overBnpcWeeklyCap');
    }
  }
  if (await isUnusualFrequency(cardholder._id)) flags.push('unusualFrequency');

  let tx;
  try {
    tx = await Transaction.create({
      reference: await nextReference(),
      cardholderId: cardholder._id,
      establishmentId,
      cashierName: cashier.name,
      cardType: cardholder.cardType,
      totalCentavos: body.totalCentavos,
      discountCentavos: body.discountCentavos,
      discountType: body.discountType,
      itemCategories: body.itemCategories,
      receiptStatus,
      cashierCorrected: body.cashierCorrected,
      flags,
      ...(receiptNumber ? { receiptNumber } : {}),
      ...(clientRequestId ? { clientRequestId } : {}),
    });
  } catch (err) {
    // Two copies of the same save arrived together: the unique index let one in.
    if (clientRequestId && isClientRequestClash(err)) {
      const saved = await Transaction.findOne({ establishmentId, clientRequestId });
      if (saved) return sendAlreadySaved(res, saved);
    }
    throw err;
  }

  tx.cardholderId = cardholder; // for the view
  res.status(201).json({
    transaction: establishmentTransactionView(tx),
    bnpcWeek: await weeklyBnpcUsage(cardholder._id),
  });
});

// ---------------------------------------------------------------------------
// History
// ---------------------------------------------------------------------------

router.get('/', establishmentOnly, validate({ query: listQuery }), async (req, res) => {
  const { from, to, cardType, receiptStatus, q, page, limit } = req.valid.query;
  const filter = { establishmentId: req.auth.establishmentId };

  const range = createdAtRange(from, to);
  if (range) filter.createdAt = range;
  if (cardType) filter.cardType = cardType;
  if (receiptStatus) filter.receiptStatus = receiptStatus;
  if (q) {
    const pattern = new RegExp(escapeRegex(q), 'i');
    const holders = await Cardholder.find({ displayName: pattern }).select('_id').limit(500).lean();
    filter.$or = [{ reference: pattern }, { cardholderId: { $in: holders.map((h) => h._id) } }];
  }

  const [total, items] = await Promise.all([
    Transaction.countDocuments(filter),
    Transaction.find(filter)
      .sort({ createdAt: -1, _id: -1 })
      .skip((page - 1) * limit)
      .limit(limit)
      .populate('cardholderId', CARDHOLDER_FIELDS),
  ]);

  res.json({ items: items.map(establishmentTransactionView), page, limit, total });
});

router.get(
  '/:reference',
  establishmentOnly,
  validate({ params: referenceParams }),
  async (req, res) => {
    const tx = await Transaction.findOne({
      reference: req.valid.params.reference,
      establishmentId: req.auth.establishmentId,
    }).populate('cardholderId', CARDHOLDER_FIELDS);
    if (!tx) throw notFound('TRANSACTION_NOT_FOUND', 'Transaction not found.');
    res.json({ transaction: establishmentTransactionView(tx) });
  },
);

// ---------------------------------------------------------------------------
// Receipt image (GridFS)
// ---------------------------------------------------------------------------

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: env.receiptImageMaxBytes, files: 1, fields: 0 },
  fileFilter: (_req, file, cb) => {
    if (['image/jpeg', 'image/png'].includes(file.mimetype)) cb(null, true);
    else cb(new HttpError(415, 'UNSUPPORTED_IMAGE', 'Upload a JPEG or PNG image.'));
  },
});

function imagesEnabled(_req, _res, next) {
  if (!env.storeReceiptImages) {
    throw conflict('IMAGES_DISABLED', 'Receipt images are not stored on this server.');
  }
  next();
}

router.put(
  '/:reference/receipt-image',
  establishmentOnly,
  imagesEnabled,
  validate({ params: referenceParams }),
  upload.single('image'),
  async (req, res) => {
    if (!req.file) throw badRequest('IMAGE_REQUIRED', 'Attach the photo in the "image" field.');
    const contentType = detectImageType(req.file.buffer);
    if (!contentType) throw new HttpError(415, 'UNSUPPORTED_IMAGE', 'Upload a JPEG or PNG image.');

    const { reference } = req.valid.params;
    const tx = await Transaction.findOne({ reference, establishmentId: req.auth.establishmentId });
    if (!tx) throw notFound('TRANSACTION_NOT_FOUND', 'Transaction not found.');

    await saveReceiptImage(reference, req.file.buffer, contentType);
    const receiptImageUrl = `${env.apiBasePath}/transactions/${reference}/receipt-image`;
    await Transaction.updateOne({ _id: tx._id }, { $set: { receiptImageUrl } });
    res.json({ receiptImageUrl });
  },
);

router.get(
  '/:reference/receipt-image',
  requireAuth('establishment', 'cardholder'),
  validate({ params: referenceParams }),
  async (req, res) => {
    const owner =
      req.auth.role === 'establishment'
        ? { establishmentId: req.auth.establishmentId }
        : { cardholderId: req.auth.cardholderId };
    const tx = await Transaction.exists({ reference: req.valid.params.reference, ...owner });
    if (!tx) throw notFound('TRANSACTION_NOT_FOUND', 'Transaction not found.');

    const image = await openReceiptImage(req.valid.params.reference);
    if (!image) throw notFound('IMAGE_NOT_FOUND', 'No photo for this transaction.');

    res.set({
      'Content-Type': image.contentType,
      'Content-Length': String(image.length),
      'Cache-Control': 'private, no-store',
    });
    // pipeline also ends cleanly when the client disconnects mid-download.
    await pipeline(image.stream, res);
  },
);

export default router;
