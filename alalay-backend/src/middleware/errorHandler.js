import mongoose from 'mongoose';
import multer from 'multer';
import { ZodError } from 'zod';

import { HttpError } from '../utils/httpError.js';

function send(res, status, code, message, details) {
  const error = { code, message };
  if (details !== undefined) error.details = details;
  res.status(status).json({ error });
}

export function notFoundHandler(_req, res) {
  send(res, 404, 'NOT_FOUND', 'Route not found.');
}

/**
 * Maps every error to `{ error: { code, message, details? } }`.
 * Messages never echo submitted values, which may contain ID numbers.
 */
// eslint-disable-next-line no-unused-vars
export function errorHandler(err, req, res, next) {
  if (res.headersSent) {
    next(err);
    return;
  }

  if (err instanceof HttpError) {
    if (err.details?.retryAfterSeconds) {
      res.set('Retry-After', String(err.details.retryAfterSeconds));
    }
    send(res, err.status, err.code, err.message, err.details);
    return;
  }

  if (err instanceof ZodError) {
    send(res, 400, 'VALIDATION_ERROR', 'Some values are missing or not valid.', {
      issues: err.issues.map((i) => ({ path: i.path.join('.'), message: i.message })),
    });
    return;
  }

  if (err instanceof mongoose.Error.ValidationError) {
    send(res, 400, 'VALIDATION_ERROR', 'Some values are missing or not valid.', {
      issues: Object.values(err.errors).map((e) => ({
        path: e.path,
        message: `${e.path} is not valid (${e.kind}).`,
      })),
    });
    return;
  }

  if (err instanceof mongoose.Error.CastError) {
    send(res, 400, 'INVALID_ID', `Invalid value for ${err.path}.`);
    return;
  }

  if (err?.code === 11000) {
    send(res, 409, 'DUPLICATE_KEY', 'This record already exists.', {
      fields: Object.keys(err.keyPattern ?? {}),
    });
    return;
  }

  if (err instanceof multer.MulterError) {
    if (err.code === 'LIMIT_FILE_SIZE') {
      send(res, 413, 'FILE_TOO_LARGE', 'The image is too large.');
    } else {
      send(res, 400, 'UPLOAD_ERROR', 'The upload could not be read.', { reason: err.code });
    }
    return;
  }

  if (err?.type === 'entity.parse.failed') {
    send(res, 400, 'INVALID_JSON', 'The request body is not valid JSON.');
    return;
  }
  if (err?.type === 'entity.too.large') {
    send(res, 413, 'PAYLOAD_TOO_LARGE', 'The request body is too large.');
    return;
  }

  // Unexpected: log the stack only (no request data).
  console.error(err);
  send(res, 500, 'INTERNAL_ERROR', 'Something went wrong. Try again.');
}
