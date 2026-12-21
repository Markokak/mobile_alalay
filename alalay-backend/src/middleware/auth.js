import { PIN_SCOPE, verifyPinToken, verifySessionToken } from '../services/tokens.js';
import { HttpError, forbidden, unauthorized } from '../utils/httpError.js';

function bearerToken(req) {
  const header = req.get('authorization') ?? '';
  const match = /^Bearer\s+(.+)$/i.exec(header);
  return match ? match[1].trim() : null;
}

/** Requires a valid session token; optionally restricts the role. */
export function requireAuth(...roles) {
  return (req, _res, next) => {
    const token = bearerToken(req);
    if (!token) throw unauthorized('AUTH_REQUIRED', 'Sign in to continue.');
    let payload;
    try {
      payload = verifySessionToken(token);
    } catch (err) {
      throw unauthorized(
        err?.name === 'TokenExpiredError' ? 'TOKEN_EXPIRED' : 'TOKEN_INVALID',
        'Your session has ended. Sign in again.',
      );
    }
    if (roles.length > 0 && !roles.includes(payload.role)) {
      throw forbidden('FORBIDDEN', 'This account cannot use this endpoint.');
    }
    req.auth = payload;
    next();
  };
}

/** `/establishments/:id/*` must be the establishment in the token. */
export function requireOwnEstablishment(req, _res, next) {
  if (!req.auth?.establishmentId || req.params.id !== req.auth.establishmentId) {
    throw forbidden('FORBIDDEN', 'This establishment does not belong to your account.');
  }
  next();
}

/** Cashier-list edits need a fresh PIN token in `X-Pin-Token`. */
export function requirePinToken(req, _res, next) {
  const token = req.get('x-pin-token');
  if (!token) throw new HttpError(403, 'PIN_REQUIRED', 'Enter the establishment PIN first.');
  let payload;
  try {
    payload = verifyPinToken(token);
  } catch {
    throw new HttpError(403, 'PIN_TOKEN_INVALID', 'Enter the establishment PIN again.');
  }
  if (payload.scope !== PIN_SCOPE || payload.sub !== req.auth?.establishmentId) {
    throw new HttpError(403, 'PIN_TOKEN_INVALID', 'Enter the establishment PIN again.');
  }
  next();
}
