import jwt from 'jsonwebtoken';

import { env } from '../config/env.js';

const ISSUER = 'alalay-api';
const SESSION_AUDIENCE = 'alalay-apps';

function expiresAtOf(token) {
  const { exp } = jwt.decode(token);
  return exp ? new Date(exp * 1000).toISOString() : null;
}

/**
 * Session token for the mobile apps.
 * - Store: { sub, role, establishmentId, bypass? }. Ends after JWT_EXPIRES_IN.
 * - Cardholder: { sub, role, cardholderId, sid }. Has no end date, because
 *   the cardholder stays signed in: the account, the phone (`sid`) and the
 *   PIN date are checked in the database on every request (requireAuth).
 */
export function signSessionToken(payload) {
  const token = jwt.sign(payload, env.jwtSecret, {
    algorithm: 'HS256',
    issuer: ISSUER,
    audience: SESSION_AUDIENCE,
    ...(payload.role === 'cardholder' ? {} : { expiresIn: env.jwtExpiresIn }),
  });
  return { token, tokenType: 'Bearer', expiresAt: expiresAtOf(token) };
}

export function verifySessionToken(token) {
  return jwt.verify(token, env.jwtSecret, {
    algorithms: ['HS256'],
    issuer: ISSUER,
    audience: SESSION_AUDIENCE,
  });
}
