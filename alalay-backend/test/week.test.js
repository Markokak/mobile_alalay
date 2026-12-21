import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { formatReference } from '../src/services/reference.js';
import { businessWeekRange, businessYear2, parseDateOnly, parseQueryDate } from '../src/utils/week.js';

describe('businessWeekRange (Asia/Manila, Monday start)', () => {
  it('Sunday 23:30 Manila belongs to the week that started the previous Monday', () => {
    // 2026-11-29 is a Sunday. 23:30 Manila = 15:30 UTC.
    const { weekStart, weekEnd } = businessWeekRange(new Date('2026-11-29T15:30:00Z'));
    assert.equal(weekStart.toISOString(), '2026-11-22T16:00:00.000Z'); // Mon 23 Nov 00:00 Manila
    assert.equal(weekEnd.toISOString(), '2026-11-29T16:00:00.000Z'); // Mon 30 Nov 00:00 Manila
  });

  it('Monday 00:10 Manila starts a new week', () => {
    // Monday 2026-11-30 00:10 Manila = Sunday 16:10 UTC.
    const { weekStart, weekEnd } = businessWeekRange(new Date('2026-11-29T16:10:00Z'));
    assert.equal(weekStart.toISOString(), '2026-11-29T16:00:00.000Z');
    assert.equal(weekEnd.toISOString(), '2026-12-06T16:00:00.000Z');
  });

  it('the week boundary instant belongs to the new week', () => {
    const { weekStart } = businessWeekRange(new Date('2026-11-29T16:00:00Z'));
    assert.equal(weekStart.toISOString(), '2026-11-29T16:00:00.000Z');
  });

  it('weeks are exactly seven days long', () => {
    const { weekStart, weekEnd } = businessWeekRange(new Date('2026-03-04T03:00:00Z'));
    assert.equal(weekEnd - weekStart, 7 * 24 * 60 * 60 * 1000);
  });

  it('supports another start day', () => {
    const { weekStart } = businessWeekRange(new Date('2026-11-25T04:00:00Z'), { weekStartsOn: 0 });
    assert.equal(weekStart.toISOString(), '2026-11-21T16:00:00.000Z'); // Sun 22 Nov 00:00 Manila
  });
});

describe('reference year (Manila New Year)', () => {
  it('31 Dec 23:59 Manila is still the old year', () => {
    assert.equal(businessYear2(new Date('2026-12-31T15:59:59Z')), '26');
  });

  it('1 Jan 00:30 Manila is the new year, while UTC is still 31 Dec', () => {
    assert.equal(businessYear2(new Date('2026-12-31T16:30:00Z')), '27');
  });

  it('formats references', () => {
    assert.equal(formatReference('27', 1), 'ALY-27-0000001');
    assert.equal(formatReference('26', 9_999_999), 'ALY-26-9999999');
    assert.throws(() => formatReference('26', 10_000_000), RangeError);
    assert.throws(() => formatReference('26', 0), RangeError);
  });
});

describe('parseDateOnly', () => {
  it('parses YYYY-MM-DD to UTC midnight', () => {
    assert.equal(parseDateOnly('1955-03-14').toISOString(), '1955-03-14T00:00:00.000Z');
    assert.equal(parseDateOnly('2024-02-29').toISOString(), '2024-02-29T00:00:00.000Z');
  });

  it('rejects impossible and malformed dates', () => {
    for (const bad of ['2026-02-30', '2025-02-29', '2026-13-01', '2026-00-10', '1955-3-14', '14/03/1955', '', null, 19550314]) {
      assert.equal(parseDateOnly(bad), null, `expected null for ${bad}`);
    }
  });
});

describe('parseQueryDate', () => {
  it('treats a date as a whole Manila day', () => {
    assert.equal(parseQueryDate('2026-11-25').toISOString(), '2026-11-24T16:00:00.000Z');
    assert.equal(parseQueryDate('2026-11-25', { bound: 'to' }).toISOString(), '2026-11-25T16:00:00.000Z');
  });

  it('passes ISO date-times through and rejects junk', () => {
    assert.equal(parseQueryDate('2026-11-25T02:42:00Z').toISOString(), '2026-11-25T02:42:00.000Z');
    assert.equal(parseQueryDate('yesterday'), null);
  });
});
