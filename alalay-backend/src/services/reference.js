import { Counter } from '../models/Counter.js';
import { businessYear2 } from '../utils/week.js';

const MAX_SEQ = 9_999_999;

/** `ALY-26-0000042` */
export function formatReference(year2, seq) {
  if (!Number.isInteger(seq) || seq < 1 || seq > MAX_SEQ) {
    throw new RangeError(`Reference sequence out of range: ${seq}`);
  }
  return `ALY-${year2}-${String(seq).padStart(7, '0')}`;
}

/** Next transaction reference for the current Manila year (atomic). */
export async function nextReference(now = new Date()) {
  const year2 = businessYear2(now);
  const counter = await Counter.findOneAndUpdate(
    { _id: `txn-${year2}` },
    { $inc: { seq: 1 } },
    { upsert: true, returnDocument: 'after' },
  );
  return formatReference(year2, counter.seq);
}
