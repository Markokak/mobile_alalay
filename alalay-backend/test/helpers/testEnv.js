/**
 * Settings for every test. Imported first, before any src module reads the
 * environment. dotenv never overrides a variable that is already set, so a
 * local .env (for example one with an Atlas URI) cannot change the tests.
 */
const TEST_ENV = {
  NODE_ENV: 'test',
  // Never used: each test file connects to its own in-memory MongoDB. A local
  // address here makes a mistake fail instead of reaching Atlas.
  MONGODB_URI: 'mongodb://127.0.0.1:1/unused',
  MONGODB_DB_NAME: 'alalay-test',
  JWT_SECRET: 'test-only-jwt-secret-not-used-anywhere-else-0123456789',
  JWT_EXPIRES_IN: '1h',
  PIN_TOKEN_EXPIRES_IN: '5m',
  BCRYPT_COST: '4',
  ALLOW_BYPASS_AUTH: 'false',
  BYPASS_DEFAULT_PIN: '1234',
  CORS_ORIGINS: 'http://localhost:5173',
  TRUST_PROXY: '0',
  STORE_RECEIPT_IMAGES: 'true',
  RECEIPT_IMAGE_MAX_BYTES: '5242880',
  ENABLE_DUPLICATE_RECEIPT_CHECK: 'false',
  BNPC_WEEKLY_CAP_DISCOUNT_CENTAVOS: '12500',
  BNPC_WEEKLY_CAP_PURCHASES_CENTAVOS: '250000',
  BNPC_CARRY_OVER: 'false',
  WEEK_STARTS_ON: '1',
  BUSINESS_TZ_OFFSET_MINUTES: '480',
  PIN_MAX_ATTEMPTS: '5',
  PIN_LOCK_SECONDS: '30',
  ID_NUMBER_PATTERN: '^(SC|PWD)-[A-Z0-9]{4}-\\d{4}-\\d{4}$',
  UNUSUAL_FREQUENCY_MAX_TRANSACTIONS: '3',
  UNUSUAL_FREQUENCY_PERIOD: 'day',
  SEED_ESTABLISHMENT_PASSWORD: 'test-seed-password',
  SEED_ESTABLISHMENT_PIN: '1234',
};

for (const [name, value] of Object.entries(TEST_ENV)) process.env[name] = value;
