import multer from 'multer';

import { env } from '../config/env.js';
import { badRequest } from '../utils/httpError.js';

const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: env.receiptImageMaxBytes, files: 1, fields: 1, fieldSize: 100 * 1024 },
}).single('image');

/**
 * Reads the one request that saves a transaction (`multipart/form-data`): the
 * photo in the file field `image` (kept in memory as `req.file`) and the
 * values as JSON text in the field `data` (parsed into `req.body`).
 */
export function receiptUpload(req, res, next) {
  upload(req, res, (err) => {
    if (err) {
      // Not a multer limit: the upload was cut off or is not readable.
      next(
        err instanceof multer.MulterError
          ? err
          : badRequest('UPLOAD_ERROR', 'The upload could not be read. Nothing was saved.'),
      );
      return;
    }
    const data = req.body?.data;
    if (typeof data !== 'string') {
      next(
        badRequest(
          'VALIDATION_ERROR',
          'Send multipart/form-data: the values as JSON in "data" and the photo in "image".',
        ),
      );
      return;
    }
    try {
      req.body = JSON.parse(data);
    } catch {
      next(badRequest('INVALID_JSON', 'The "data" field is not valid JSON.'));
      return;
    }
    next();
  });
}
