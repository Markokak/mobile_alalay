/**
 * Validates `req.body`, `req.query` and `req.params` with zod schemas.
 * Parsed values go to `req.valid` (Express 5 makes `req.query` read-only).
 * A ZodError is turned into a 400 by the error handler.
 */
export function validate({ body, query, params } = {}) {
  return (req, _res, next) => {
    req.valid = {
      body: body ? body.parse(req.body ?? {}) : undefined,
      query: query ? query.parse(req.query ?? {}) : undefined,
      params: params ? params.parse(req.params ?? {}) : undefined,
    };
    next();
  };
}
