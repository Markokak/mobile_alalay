import jwt from 'jsonwebtoken';

import { env } from '../config/env.js';

const ISSUER = 'alalay-api';
const SESSION_AUDIENCE = 'alalay-apps';

function expiresAtOf(token) {
  const { exp } = jwt.decode(token);
  return new Date(exp * 1000).toISOString();
}

/**
 * Session token for the mobile apps.
 * payload: { sub, role, establishmentId?, cardholderId?, bypass? }
 */
export function signSessionToken(payload) {
  const token = jwt.sign(payload, env.jwtSecret, {
    algorithm: 'HS256',
    issuer: ISSUER,
    audience: SESSION_AUDIENCE,
    expiresIn: env.jwtExpiresIn,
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
