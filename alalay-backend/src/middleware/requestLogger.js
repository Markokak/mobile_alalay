import morgan from 'morgan';

/**
 * Removes card ID numbers and query strings from a URL before it is logged.
 * Bodies are never logged.
 */
export function redactUrl(url) {
  const path = String(url ?? '').split('?')[0];
  return path
    .replace(/\/cards\/verify\/[^/]+/g, '/cards/verify/[redacted]')
    .replace(/\/cards\/(?!verify\/)[^/]+\/bnpc-usage/g, '/cards/[redacted]/bnpc-usage');
}

morgan.token('safe-url', (req) => redactUrl(req.originalUrl ?? req.url));

export const requestLogger = morgan(
  ':method :safe-url :status :res[content-length] - :response-time ms',
);
