import './helpers/testEnv.js';

import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { readChoice } from '../src/config/env.js';
import { cardState, cardValidUntil, isCardExpired } from '../src/services/cardValidity.js';
import {
  businessDateString,
  businessDayRange,
  businessMonthRange,
  businessPeriodRange,
  toBusinessDateOnly,
} from '../src/utils/week.js';

describe('Manila day, week and month ranges', () => {
  it('a Manila day runs 00:00 to 00:00 (16:00 to 16:00 UTC)', () => {
    // 22 Dec 2026 08:30 Manila = 00:30 UTC.
    const { start, end } = businessDayRange(new Date('2026-12-22T00:30:00Z'));
    assert.equal(start.toISOString(), '2026-12-21T16:00:00.000Z');
    assert.equal(end.toISOString(), '2026-12-22T16:00:00.000Z');
  });

  it('23:59:59 and 00:00 the next morning are different Manila days', () => {
    const late = businessDayRange(new Date('2026-12-22T15:59:59.999Z'));
    const nextDay = businessDayRange(new Date('2026-12-22T16:00:00.000Z'));
    assert.equal(late.end.toISOString(), nextDay.start.toISOString());
    assert.equal(nextDay.start.toISOString(), '2026-12-22T16:00:00.000Z');
  });

  it('a Manila month, including the December to January rollover', () => {
    const december = businessMonthRange(new Date('2026-12-31T15:59:00Z')); // 31 Dec 23:59 Manila
    assert.equal(december.start.toISOString(), '2026-11-30T16:00:00.000Z');
    assert.equal(december.end.toISOString(), '2026-12-31T16:00:00.000Z');
    const january = businessMonthRange(new Date('2026-12-31T16:00:00Z')); // 1 Jan 00:00 Manila
    assert.equal(january.start.toISOString(), '2026-12-31T16:00:00.000Z');
    assert.equal(january.end.toISOString(), '2027-01-31T16:00:00.000Z');
  });

  it('businessPeriodRange gives day, week (Monday start) and month; other values throw', () => {
    const at = new Date('2026-12-23T04:00:00Z'); // Wednesday 23 Dec 12:00 Manila
    assert.deepEqual(businessPeriodRange('day', at), businessDayRange(at));
    const week = businessPeriodRange('week', at);
    assert.equal(week.start.toISOString(), '2026-12-20T16:00:00.000Z'); // Mon 21 Dec 00:00 Manila
    assert.equal(week.end.toISOString(), '2026-12-27T16:00:00.000Z'); // Mon 28 Dec 00:00 Manila
    assert.deepEqual(businessPeriodRange('month', at), businessMonthRange(at));
    assert.throws(() => businessPeriodRange('year', at), RangeError);
  });
});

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

  it('cardState checks notFound, then inactive, then expired', () => {
    const after = new Date('2027-04-01T00:00:00Z');
    assert.equal(cardState(null, after), 'notFound');
    assert.equal(cardState({ status: 'inactive', expiryDate: expiry }, after), 'inactive');
    assert.equal(cardState({ status: 'active', expiryDate: expiry }, after), 'expired');
    assert.equal(cardState({ status: 'active' }, after), 'valid');
    assert.equal(
      cardState({ status: 'active', expiryDate: expiry }, new Date('2027-03-31T12:00:00Z')),
      'valid',
    );
  });
});

describe('readChoice (environment values from a fixed list)', () => {
  const NAME = 'ALALAY_TEST_CHOICE';
  const choices = ['day', 'week', 'month'];

  it('accepts a listed value in any case and falls back when empty', () => {
    process.env[NAME] = 'Week';
    assert.equal(readChoice(NAME, 'day', choices), 'week');
    process.env[NAME] = '  ';
    assert.equal(readChoice(NAME, 'day', choices), 'day');
    delete process.env[NAME];
    assert.equal(readChoice(NAME, 'day', choices), 'day');
  });

  it('rejects any other value', () => {
    process.env[NAME] = 'fortnight';
    assert.throws(() => readChoice(NAME, 'day', choices), /must be one of: day, week, month/);
    delete process.env[NAME];
  });
});
