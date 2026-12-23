import './helpers/testEnv.js';

import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { cardState, cardValidUntil, isCardExpired } from '../src/services/cardValidity.js';
import { businessDateString, toBusinessDateOnly } from '../src/utils/week.js';

describe('card expiry: valid through the end of the expiry date, Asia/Manila', () => {
  const expiry = new Date('2027-03-31T00:00:00Z'); // date only, as stored

  it('valid until 23:59:59.999 Manila on the expiry date, expired at 00:00 the next day', () => {
    assert.equal(cardValidUntil(expiry).toISOString(), '2027-03-31T16:00:00.000Z');
    assert.equal(isCardExpired(expiry, new Date('2027-03-31T15:59:59.999Z')), false);
    assert.equal(isCardExpired(expiry, new Date('2027-03-31T16:00:00.000Z')), true);
  });

  it('a date stored at Manila midnight means the same day', () => {
    const manilaMidnight = new Date('2027-03-30T16:00:00Z'); // 31 Mar 00:00 Manila
    assert.equal(cardValidUntil(manilaMidnight).toISOString(), '2027-03-31T16:00:00.000Z');
    assert.equal(businessDateString(manilaMidnight), '2027-03-31');
    assert.equal(toBusinessDateOnly(manilaMidnight).toISOString(), '2027-03-31T00:00:00.000Z');
  });

  it('no expiry date: the card never expires', () => {
    for (const none of [undefined, null, new Date('not a date')]) {
      assert.equal(cardValidUntil(none), null);
      assert.equal(isCardExpired(none, new Date('2100-01-01T00:00:00Z')), false);
      assert.equal(businessDateString(none), null);
    }
  });

  it('cardState checks notFound, then revoked or inactive, then expired', () => {
    const after = new Date('2027-04-01T00:00:00Z');
    assert.equal(cardState(null, after), 'notFound');
    assert.equal(cardState({ status: 'revoked', expiryDate: expiry }, after), 'revoked');
    assert.equal(cardState({ status: 'inactive', expiryDate: expiry }, after), 'inactive');
    assert.equal(cardState({ status: 'active', expiryDate: expiry }, after), 'expired');
    assert.equal(cardState({ status: 'active' }, after), 'valid');
    assert.equal(
      cardState({ status: 'active', expiryDate: expiry }, new Date('2027-03-31T12:00:00Z')),
      'valid',
    );
  });
});
