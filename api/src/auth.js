'use strict';
const crypto = require('node:crypto');
const { HttpError } = require('./errors');

// Passwords: scrypt (built into Node, no native module to build), a random salt per password, compared in constant time.
// It is asynchronous on purpose: the synchronous form blocks the whole server for tens of milliseconds per login, so a handful of
// logins a second would stop every other request. At most two hashes run at once, so a flood of logins cannot use up the thread
// pool the database and the file system share; the rest wait their turn.
const SCRYPT = { N: 16384, r: 8, p: 1 };
const MAX_HASHING = 2;
let hashing = 0;
const waiting = [];

async function limited(work) {
  if (hashing >= MAX_HASHING) await new Promise((resolve) => waiting.push(resolve)); // the slot is handed over, not re-counted
  else hashing += 1;
  try {
    return await work();
  } finally {
    const next = waiting.shift();
    if (next) next();
    else hashing -= 1;
  }
}

const derive = (password, salt, length) =>
  limited(() => new Promise((resolve, reject) => {
    crypto.scrypt(password, salt, length, SCRYPT, (err, key) => (err ? reject(err) : resolve(key)));
  }));

async function hashPassword(password) {
  const salt = crypto.randomBytes(16);
  const key = await derive(password, salt, 64);
  return `scrypt$${salt.toString('base64')}$${key.toString('base64')}`;
}

async function verifyPassword(password, stored) {
  const [kind, saltB64, keyB64] = String(stored).split('$');
  if (kind !== 'scrypt' || !saltB64 || !keyB64) return false;
  const expected = Buffer.from(keyB64, 'base64');
  const key = await derive(password, Buffer.from(saltB64, 'base64'), expected.length);
  return crypto.timingSafeEqual(key, expected);
}

// Access tokens: a signed, expiring statement "this is user N". Short life (15 minutes); the secret is the platform's APP_SECRET.
const b64 = (buf) => Buffer.from(buf).toString('base64url');

function signToken(userId, secret, ttlSeconds = 900, now = Date.now()) {
  const body = b64(JSON.stringify({ sub: userId, exp: Math.floor(now / 1000) + ttlSeconds }));
  const sig = b64(crypto.createHmac('sha256', secret).update(body).digest());
  return `v1.${body}.${sig}`;
}

function verifyToken(token, secret, now = Date.now()) {
  const [v, body, sig] = String(token).split('.');
  if (v !== 'v1' || !body || !sig) return null;
  const want = crypto.createHmac('sha256', secret).update(body).digest();
  const got = Buffer.from(sig, 'base64url');
  if (got.length !== want.length || !crypto.timingSafeEqual(got, want)) return null;
  let claims;
  try {
    claims = JSON.parse(Buffer.from(body, 'base64url').toString());
  } catch {
    return null;
  }
  if (!Number.isInteger(claims.sub) || !Number.isInteger(claims.exp) || claims.exp * 1000 < now) return null;
  return claims;
}

// Deny by default: a route behind this has a user or it does not run.
function requireAuth(secret) {
  return (req, _res, next) => {
    const header = req.get('authorization') || '';
    const claims = header.startsWith('Bearer ') ? verifyToken(header.slice(7), secret) : null;
    if (!claims) return next(new HttpError(401, 'unauthenticated', 'a valid access token is required'));
    req.user = { id: claims.sub };
    return next();
  };
}

module.exports = { hashPassword, verifyPassword, signToken, verifyToken, requireAuth };
