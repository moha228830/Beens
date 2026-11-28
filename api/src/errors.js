'use strict';
const { ZodError } = require('zod');

// One error shape for the whole API: { error: { code, message, details? } }. 4xx is the caller's fault and says what to fix;
// 5xx never says anything about the inside (no message, no stack, no SQL).
class HttpError extends Error {
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

function notFound(_req, res) {
  res.status(404).json({ error: { code: 'not_found', message: 'no such route' } });
}

// eslint-disable-next-line no-unused-vars
function errorHandler(err, req, res, _next) {
  if (err instanceof ZodError) {
    const details = err.issues.map((i) => ({ field: i.path.join('.'), problem: i.message }));
    return res.status(400).json({ error: { code: 'invalid_request', message: 'the request is not valid', details } });
  }
  if (err instanceof HttpError) {
    return res.status(err.status).json({ error: { code: err.code, message: err.message } });
  }
  if (err && err.type === 'entity.too.large') {
    return res.status(413).json({ error: { code: 'too_large', message: 'the request body is too large' } });
  }
  if (err && err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: { code: 'invalid_json', message: 'the body is not valid JSON' } });
  }
  console.error(JSON.stringify({ msg: 'unhandled error', name: err && err.name, id: req.id })); // the detail stays in the log, not the answer
  return res.status(500).json({ error: { code: 'internal', message: 'something went wrong' } });
}

module.exports = { HttpError, notFound, errorHandler };
