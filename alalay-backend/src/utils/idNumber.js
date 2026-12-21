import { rules } from '../config/rules.js';

const PREFIX = /^(SC|PWD)(?=-)/;
const SEPARATOR = /[-\s]/;

/** Trims and upper-cases an ID number. Returns '' for non-strings. */
export function normalizeIdNumber(raw) {
  return typeof raw === 'string' ? raw.trim().toUpperCase() : '';
}

/** True when the (normalized) value matches the configured ID pattern. */
export function isValidIdNumber(idNumber) {
  return rules.idNumberPattern.test(normalizeIdNumber(idNumber));
}

/** `SC-...` → `sc`, `PWD-...` → `pwd`, anything else → null. */
export function cardTypeFromIdNumber(idNumber) {
  const match = PREFIX.exec(normalizeIdNumber(idNumber));
  if (!match) return null;
  return match[1] === 'SC' ? 'sc' : 'pwd';
}

/**
 * Masks an ID number for display and logs. Keeps the `SC`/`PWD` prefix, the
 * separators and the last characters; everything else becomes `*`.
 * `SC-DEMO-0187-2041` → `SC-****-****-*041`.
 */
export function maskIdNumber(idNumber, visible = rules.maskVisibleChars) {
  const id = normalizeIdNumber(idNumber);
  if (!id) return '—';

  const prefixLength = PREFIX.exec(id)?.[0].length ?? 0;
  const candidates = [];
  for (let i = id.length - 1; i >= prefixLength; i -= 1) {
    if (!SEPARATOR.test(id[i])) candidates.push(i);
  }
  // Very short values: reveal fewer so the value is never shown whole.
  const revealCount =
    candidates.length <= visible ? Math.max(0, Math.min(visible, candidates.length - 1)) : visible;
  const revealed = new Set(candidates.slice(0, revealCount));

  let out = '';
  for (let i = 0; i < id.length; i += 1) {
    const ch = id[i];
    out += i < prefixLength || SEPARATOR.test(ch) || revealed.has(i) ? ch : '*';
  }
  return out;
}
