import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import {
  cardTypeFromIdNumber,
  isValidIdNumber,
  maskIdNumber,
  normalizeIdNumber,
} from '../src/utils/idNumber.js';

describe('maskIdNumber', () => {
  it('keeps the prefix, separators and the last 3 characters', () => {
    assert.equal(maskIdNumber('SC-DEMO-0187-2041'), 'SC-****-****-*041');
  });

  it('works for PWD cards', () => {
    assert.equal(maskIdNumber('PWD-DEMO-1201-3344'), 'PWD-****-****-*344');
  });

  it('normalizes case and whitespace first', () => {
    assert.equal(maskIdNumber('  sc-demo-0187-2041 '), 'SC-****-****-*041');
  });

  it('masks values without a known prefix', () => {
    assert.equal(maskIdNumber('ABC12345'), '*****345');
  });

  it('never reveals a very short value whole', () => {
    assert.equal(maskIdNumber('AB'), '*B');
    assert.equal(maskIdNumber('7'), '*');
  });

  it('returns a dash for empty or non-string input', () => {
    assert.equal(maskIdNumber(''), '—');
    assert.equal(maskIdNumber(undefined), '—');
    assert.equal(maskIdNumber(42), '—');
  });
});

describe('ID number pattern', () => {
  const valid = ['SC-DEMO-0187-2041', 'PWD-DEMO-1201-3344', 'SC-DEV0-0000-0001', 'sc-demo-0187-2041'];
  const invalid = [
    '',
    'SC-DEM-0187-2041',
    'SC-DEMO-187-2041',
    'SC-DEMO-0187-20411',
    'XX-DEMO-0187-2041',
    'SCDEMO01872041',
    'SC DEMO 0187 2041',
    'SC-DEMO-0187-2041; DROP',
  ];

  for (const id of valid) {
    it(`accepts ${id}`, () => assert.equal(isValidIdNumber(id), true));
  }
  for (const id of invalid) {
    it(`rejects "${id}"`, () => assert.equal(isValidIdNumber(id), false));
  }

  it('normalizes to uppercase', () => {
    assert.equal(normalizeIdNumber(' pwd-demo-1201-3344 '), 'PWD-DEMO-1201-3344');
  });

  it('derives the card type from the prefix', () => {
    assert.equal(cardTypeFromIdNumber('SC-DEMO-0187-2041'), 'sc');
    assert.equal(cardTypeFromIdNumber('PWD-DEMO-1201-3344'), 'pwd');
    assert.equal(cardTypeFromIdNumber('XX-DEMO-0187-2041'), null);
  });
});
