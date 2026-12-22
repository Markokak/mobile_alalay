import dotenv from 'dotenv';

dotenv.config({ quiet: true });

export function readString(name, fallback = '') {
  const value = process.env[name];
  return value === undefined || value.trim() === '' ? fallback : value.trim();
}

export function readInt(name, fallback, { min = -Infinity, max = Infinity } = {}) {
  const raw = readString(name);
  if (raw === '') return fallback;
  const value = Number(raw);
  if (!Number.isInteger(value) || value < min || value > max) {
    throw new Error(`${name} must be an integer between ${min} and ${max}.`);
  }
  return value;
}

export function readBool(name, fallback) {
  const raw = readString(name).toLowerCase();
  if (raw === '') return fallback;
  if (['true', '1', 'yes'].includes(raw)) return true;
  if (['false', '0', 'no'].includes(raw)) return false;
  throw new Error(`${name} must be true or false.`);
}

/** One of `choices` (compared in lowercase). */
export function readChoice(name, fallback, choices) {
  const raw = readString(name).toLowerCase();
  if (raw === '') return fallback;
  if (!choices.includes(raw)) {
    throw new Error(`${name} must be one of: ${choices.join(', ')}.`);
  }
  return raw;
}

function readTrustProxy() {
  const raw = readString('TRUST_PROXY', '0');
  if (/^\d+$/.test(raw)) return Number(raw);
  if (raw === 'true') return true;
  if (raw === 'false') return false;
  return raw; // e.g. "loopback" or a subnet list
}

const nodeEnv = readString('NODE_ENV', 'development');

export const env = Object.freeze({
  nodeEnv,
  isProduction: nodeEnv === 'production',
  isTest: nodeEnv === 'test',
  port: readInt('PORT', 3000, { min: 1, max: 65535 }),
  apiBasePath: readString('API_BASE_PATH', '/v1').replace(/\/+$/, ''),

  mongodbUri: readString('MONGODB_URI'),
  mongodbDbName: readString('MONGODB_DB_NAME', 'alalay'),

  jwtSecret: readString('JWT_SECRET'),
  jwtExpiresIn: readString('JWT_EXPIRES_IN', '12h'),
  pinTokenExpiresIn: readString('PIN_TOKEN_EXPIRES_IN', '5m'),
  bcryptCost: readInt('BCRYPT_COST', 12, { min: 4, max: 15 }),

  allowBypassAuth: readBool('ALLOW_BYPASS_AUTH', false),
  bypassDefaultPin: readString('BYPASS_DEFAULT_PIN', '1234'),

  corsOrigins: readString('CORS_ORIGINS')
    .split(',')
    .map((o) => o.trim())
    .filter(Boolean),
  trustProxy: readTrustProxy(),

  storeReceiptImages: readBool('STORE_RECEIPT_IMAGES', true),
  receiptImageMaxBytes: readInt('RECEIPT_IMAGE_MAX_BYTES', 5 * 1024 * 1024, {
    min: 1024,
    max: 50 * 1024 * 1024,
  }),
  enableDuplicateReceiptCheck: readBool('ENABLE_DUPLICATE_RECEIPT_CHECK', false),

  seedEstablishmentPassword: readString('SEED_ESTABLISHMENT_PASSWORD'),
  seedEstablishmentPin: readString('SEED_ESTABLISHMENT_PIN', '1234'),
});

/** Throws with every problem listed when the server must not start. */
export function assertStartupConfig() {
  const problems = [];
  if (!env.mongodbUri) problems.push('MONGODB_URI is required.');
  if (env.jwtSecret.length < 32) {
    problems.push('JWT_SECRET is required and must be at least 32 characters.');
  }
  if (env.allowBypassAuth && env.isProduction) {
    problems.push('ALLOW_BYPASS_AUTH=true is not allowed when NODE_ENV=production.');
  }
  if (!/^\d{4,6}$/.test(env.bypassDefaultPin)) {
    problems.push('BYPASS_DEFAULT_PIN must be 4 to 6 digits.');
  }
  if (problems.length > 0) {
    throw new Error(`Invalid configuration:\n- ${problems.join('\n- ')}`);
  }
}
