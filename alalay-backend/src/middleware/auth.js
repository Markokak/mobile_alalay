import { assertPinEntered, signedInAccount } from '../services/cardholderAccount.js';
import { verifySessionToken } from '../services/tokens.js';
import { forbidden, unauthorized } from '../utils/httpError.js';

function bearerToken(req) {
  const header = req.get('authorization') ?? '';
  const match = /^Bearer\s+(.+)$/i.exec(header);
  return match ? match[1].trim() : null;
}

/** Checks the token and its role. Returns the account of a cardholder. */
async function authenticate(req, roles) {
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
  return payload.role === 'cardholder' ? signedInAccount(payload) : null;
}

/**
 * Requires a valid session token; optionally restricts the role. A cardholder
 * must also have an active account, on this phone, with the PIN entered in
 * the last 7 days.
 */
export function requireAuth(...roles) {
  return async (req, _res, next) => {
    const account = await authenticate(req, roles);
    if (account) assertPinEntered(account);
    next();
  };
}

/** A signed-in cardholder whose PIN may be due: only for entering the PIN. */
export async function requireCardholderForPin(req, _res, next) {
  await authenticate(req, ['cardholder']);
  next();
}

/** `/establishments/:id/*` must be the establishment in the token. */
export function requireOwnEstablishment(req, _res, next) {
  if (!req.auth?.establishmentId || req.params.id !== req.auth.establishmentId) {
    throw forbidden('FORBIDDEN', 'This establishment does not belong to your account.');
  }
  next();
}
