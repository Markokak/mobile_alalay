import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { redactUrl } from '../src/middleware/requestLogger.js';

describe('redactUrl (no ID numbers in logs)', () => {
  it('redacts the card check', () => {
    assert.equal(redactUrl('/v1/cards/verify/SC-DEMO-0187-2041'), '/v1/cards/verify/[redacted]');
  });

  it('redacts the BNPC usage lookup', () => {
    assert.equal(redactUrl('/v1/cards/PWD-DEMO-1201-3344/bnpc-usage'), '/v1/cards/[redacted]/bnpc-usage');
  });

  it('drops query strings', () => {
    assert.equal(redactUrl('/v1/transactions?q=Rosa&from=2026-11-01'), '/v1/transactions');
  });

  it('leaves other paths alone', () => {
    assert.equal(redactUrl('/v1/transactions/ALY-26-0000042'), '/v1/transactions/ALY-26-0000042');
  });
});
