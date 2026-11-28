'use strict';
// Tests run with no database and no network: the app is built with a small in-memory stand-in for `db` that answers the few
// questions these tests ask. The platform runs this file (node --test) before a release is switched on.
const test = require('node:test');
const assert = require('node:assert/strict');
const http = require('node:http');
const { createApp } = require('../src/app');
const { loadConfig } = require('../src/config');
const { hashPassword, verifyPassword, signToken, verifyToken } = require('../src/auth');
const { adminKey } = require('../src/services/admin');
const { distanceKm, kuwaitToday } = require('../src/geo');

const config = loadConfig({ DATABASE_URL: 'postgres://test:test@localhost/test', APP_SECRET: 'x'.repeat(40) });

function fakeDb() {
  const users = [];
  const requests = [];
  return {
    users,
    requests,
    async query(text, params = []) {
      const t = text.replace(/\s+/g, ' ').trim();
      if (t.startsWith('SELECT 1')) return { rows: [{ '?column?': 1 }] };
      if (t.startsWith('INSERT INTO users')) {
        if (users.some((u) => u.phone === params[0])) throw Object.assign(new Error('duplicate'), { code: '23505' });
        const u = {
          id: users.length + 1, phone: params[0], name: params[1], password_hash: params[2], role: params[3], keeper_status: params[4],
          area: params[5], lat: params[6], lng: params[7], years_experience: params[8], available: true, created_at: new Date(0),
        };
        users.push(u);
        return { rows: [{ id: u.id }] };
      }
      if (t.startsWith('SELECT id, password_hash FROM users WHERE phone')) return { rows: users.filter((u) => u.phone === params[0]) };
      if (t.startsWith('SELECT id, phone, name, role, keeper_status')) return { rows: users.filter((u) => u.id === params[0]) };
      if (t.startsWith('INSERT INTO refresh_tokens') || t.startsWith('INSERT INTO notifications')) return { rows: [] };
      if (t.includes('FROM requests r JOIN users u') && t.includes('WHERE r.id = $1')) {
        return { rows: requests.filter((r) => r.id === params[0]).map((r) => ({ ...r, owner_name: 'x' })) };
      }
      if (t.startsWith('UPDATE requests SET status = \'accepted\'')) return { rows: [] };
      throw new Error('the test database does not know: ' + t.slice(0, 80));
    },
  };
}

async function start(db = fakeDb()) {
  const server = http.createServer(createApp({ config, db }));
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  server.unref(); // a failing assertion skips close(): the test run must still end, not hang
  const base = `http://127.0.0.1:${server.address().port}`;
  const call = async (method, path, { token, body, raw } = {}) => {
    const res = await fetch(base + path, {
      method,
      headers: { ...(token ? { authorization: `Bearer ${token}` } : {}), ...(body || raw ? { 'content-type': 'application/json' } : {}) },
      body: raw ?? (body ? JSON.stringify(body) : undefined),
    });
    const text = await res.text();
    return { status: res.status, headers: res.headers, json: text ? JSON.parse(text) : null };
  };
  return { call, db, close: () => new Promise((r) => { server.closeAllConnections?.(); server.close(r); }) };
}

const person = (phone, extra = {}) => ({ name: 'أحمد', phone, password: 'password123', role: 'citizen', area: 'الجهراء', ...extra });

test('health and readiness answer without a login', async () => {
  const { call, close } = await start();
  assert.deepEqual((await call('GET', '/healthz')).json, { ok: true });
  assert.deepEqual((await call('GET', '/readyz')).json, { ok: true });
  await close();
});

test('the answers carry security headers, a request id, and no framework name', async () => {
  const { call, close } = await start();
  const r = await call('GET', '/healthz');
  assert.ok(r.headers.get('x-request-id'));
  assert.equal(r.headers.get('x-powered-by'), null);
  assert.ok(r.headers.get('content-security-policy'));
  assert.equal(r.headers.get('x-content-type-options'), 'nosniff');
  await close();
});

test('a person registers with a phone and a password, and a duplicate phone is refused', async () => {
  const { call, close } = await start();
  const r = await call('POST', '/api/auth/register', { body: person('99887766') });
  assert.equal(r.status, 201);
  assert.ok(r.json.token && r.json.refreshToken);
  assert.equal(r.json.user.phone, '99887766');
  assert.equal(r.json.user.role, 'citizen');
  assert.equal(JSON.stringify(r.json).includes('password'), false); // the hash never leaves the server
  assert.equal((await call('POST', '/api/auth/register', { body: person('99887766') })).status, 409);
  await close();
});

test('a beekeeper starts as pending and cannot take requests until approved', async () => {
  const { call, db, close } = await start();
  const k = await call('POST', '/api/auth/register', { body: person('66554433', { role: 'beekeeper', yearsExperience: 5 }) });
  assert.equal(k.json.user.keeperStatus, 'pending');
  db.requests.push({ id: 1, user_id: 99, status: 'pending', type: 'rescue', keeper_id: null });
  const accept = await call('POST', '/api/requests/1/accept', { token: k.json.token });
  assert.equal(accept.status, 403);
  assert.equal(accept.json.error.code, 'keeper_not_approved');
  await close();
});

test('nobody reads somebody else\'s request', async () => {
  const { call, db, close } = await start();
  const a = await call('POST', '/api/auth/register', { body: person('99887766') });
  const b = await call('POST', '/api/auth/register', { body: person('55112233') });
  db.requests.push({ id: 1, user_id: a.json.user.id, status: 'accepted', type: 'rescue', keeper_id: null, phone: '99887766', address: 'x' });
  assert.equal((await call('GET', '/api/requests/1', { token: b.json.token })).status, 404); // exactly as if it did not exist
  const own = await call('GET', '/api/requests/1', { token: a.json.token });
  assert.equal(own.status, 200);
  assert.equal(own.json.phone, '99887766');
  await close();
});

test('login does not say which part was wrong', async () => {
  const { call, close } = await start();
  await call('POST', '/api/auth/register', { body: person('99887766') });
  const wrongPassword = await call('POST', '/api/auth/login', { body: { phone: '99887766', password: 'not-the-password' } });
  const noSuchUser = await call('POST', '/api/auth/login', { body: { phone: '55555555', password: 'not-the-password' } });
  assert.equal(wrongPassword.status, 401);
  assert.deepEqual(wrongPassword.json, noSuchUser.json);
  const ok = await call('POST', '/api/auth/login', { body: { phone: '99887766', password: 'password123' } });
  assert.equal(ok.status, 200);
  await close();
});

test('a route behind login refuses a missing, forged, expired or admin token', async () => {
  const { call, close } = await start();
  assert.equal((await call('GET', '/api/me')).status, 401);
  assert.equal((await call('GET', '/api/me', { token: 'v1.e30.AAAA' })).status, 401);
  assert.equal((await call('GET', '/api/me', { token: signToken(1, config.secret, 900, Date.now() - 3_600_000) })).status, 401);
  assert.equal((await call('GET', '/api/me', { token: signToken(1, 'y'.repeat(40)) })).status, 401);
  assert.equal((await call('GET', '/api/me', { token: signToken(1, adminKey(config.secret)) })).status, 401);
  await close();
});

test('a user token never opens the administrator routes', async () => {
  const { call, close } = await start();
  const u = await call('POST', '/api/auth/register', { body: person('99887766') });
  assert.equal((await call('GET', '/api/admin/overview', { token: u.json.token })).status, 401);
  assert.equal((await call('GET', '/api/admin/keepers')).status, 401);
  assert.equal((await call('POST', '/api/admin/keepers/1/approve', { token: u.json.token })).status, 401);
  await close();
});

test('bad input is a 400 that names the field, unknown fields are refused, bodies are capped', async () => {
  const { call, close } = await start();
  const badPhone = await call('POST', '/api/auth/register', { body: person('12345') });
  assert.equal(badPhone.status, 400);
  assert.equal(badPhone.json.error.details[0].field, 'phone');
  assert.equal((await call('POST', '/api/auth/register', { body: { ...person('99887766'), role: 'admin' } })).status, 400);
  assert.equal((await call('POST', '/api/auth/register', { body: { ...person('99887766'), isAdmin: true } })).status, 400);
  assert.equal((await call('POST', '/api/auth/register', { body: person('99887766', { lat: 51.5, lng: -0.1 }) })).status, 400); // not in Kuwait
  assert.equal((await call('POST', '/api/auth/login', { raw: '{not json' })).status, 400);
  assert.equal((await call('POST', '/api/auth/login', { body: { phone: '99887766', password: 'x'.repeat(200_000) } })).status, 413);
  const u = await call('POST', '/api/auth/register', { body: person('99887766') });
  const badRequest = await call('POST', '/api/requests', { token: u.json.token, body: { type: 'rescue', place: 'x', area: 'الجهراء', phone: '99887766', size: 'huge' } });
  assert.equal(badRequest.status, 400);
  assert.equal((await call('GET', '/api/requests/99999999999', { token: u.json.token })).status, 400);
  await close();
});

test('an unexpected failure is a 500 that says nothing about the inside', async () => {
  const { call, close } = await start({ query: async () => { throw new Error('connection to db refused: password=hunter2'); } });
  const r = await call('POST', '/api/auth/login', { body: { phone: '99887766', password: 'password123' } });
  assert.equal(r.status, 500);
  assert.equal(JSON.stringify(r.json).includes('hunter2'), false);
  assert.equal((await call('GET', '/readyz')).status, 503);
  await close();
});

test('passwords and tokens', async () => {
  const stored = await hashPassword('correct horse battery');
  assert.ok(stored.startsWith('scrypt$'));
  assert.notEqual(stored, await hashPassword('correct horse battery'));
  assert.equal(await verifyPassword('correct horse battery', stored), true);
  assert.equal(await verifyPassword('wrong', stored), false);
  const t = signToken(7, config.secret);
  assert.equal(verifyToken(t, config.secret).sub, 7);
  assert.equal(verifyToken(t, adminKey(config.secret)), null);
  assert.equal(verifyToken(t + 'x', config.secret), null);
});

test('distances and the Kuwaiti date', () => {
  assert.equal(distanceKm({ lat: 29.3375, lng: 47.6581 }, { lat: 29.3375, lng: 47.6581 }), 0);
  const d = distanceKm({ lat: 29.3759, lng: 47.9774 }, { lat: 29.3375, lng: 47.6581 }); // Kuwait City to Jahra, about 31 km
  assert.ok(d > 28 && d < 34, String(d));
  assert.equal(distanceKm({ lat: null, lng: null }, { lat: 29, lng: 47 }), null);
  assert.equal(kuwaitToday(Date.UTC(2026, 10, 27, 22, 0)), '2026-11-28'); // 1 a.m. in Kuwait is already the next day
});

test('the configuration stops the process when a secret is missing or short, naming the setting and never its value', () => {
  assert.throws(() => loadConfig({ DATABASE_URL: 'postgres://a:b@c/d' }), /APP_SECRET/);
  assert.throws(() => loadConfig({ DATABASE_URL: 'postgres://a:b@c/d', APP_SECRET: 'short-but-secret-value' }), (e) => /APP_SECRET/.test(e.message) && !e.message.includes('short-but'));
});
