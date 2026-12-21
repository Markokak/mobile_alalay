import { z } from 'zod';

import { parseQueryDate } from '../utils/week.js';

/** Shared query-string schemas. */

export const dateBound = (bound) =>
  z
    .string()
    .optional()
    .transform((value, ctx) => {
      if (value === undefined || value === '') return undefined;
      const date = parseQueryDate(value, { bound });
      if (!date) {
        ctx.addIssue({ code: 'custom', message: 'Use YYYY-MM-DD or an ISO date-time.' });
        return z.NEVER;
      }
      return date;
    });

export const pagination = (maxLimit, defaultLimit) => ({
  page: z.coerce.number().int().min(1).max(10_000).default(1),
  limit: z.coerce.number().int().min(1).max(maxLimit).default(defaultLimit),
});

/** `{ $gte: from, $lt: to }`, or undefined when neither is set. */
export function createdAtRange(from, to) {
  if (!from && !to) return undefined;
  return { ...(from ? { $gte: from } : {}), ...(to ? { $lt: to } : {}) };
}
