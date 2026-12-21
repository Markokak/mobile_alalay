/** Error with an HTTP status and a stable machine-readable code. */
export class HttpError extends Error {
  constructor(status, code, message, details) {
    super(message);
    this.name = 'HttpError';
    this.status = status;
    this.code = code;
    this.details = details;
  }
}

export const badRequest = (code, message, details) => new HttpError(400, code, message, details);
export const unauthorized = (code, message, details) => new HttpError(401, code, message, details);
export const forbidden = (code, message, details) => new HttpError(403, code, message, details);
export const notFound = (code, message, details) => new HttpError(404, code, message, details);
export const conflict = (code, message, details) => new HttpError(409, code, message, details);
export const unprocessable = (code, message, details) => new HttpError(422, code, message, details);
