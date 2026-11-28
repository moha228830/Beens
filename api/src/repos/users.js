'use strict';

// The SQL for accounts and refresh tokens. One function per question; every statement is parameterised.

async function create(db, u) {
  try {
    const r = await db.query(
      `INSERT INTO users (phone, name, password_hash, role, keeper_status, area, lat, lng, years_experience)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING id`,
      [u.phone, u.name, u.passwordHash, u.role, u.keeperStatus, u.area, u.lat, u.lng, u.years],
    );
    return r.rows[0];
  } catch (e) {
    if (e && e.code === '23505') return null; // the phone number is taken (unique violation)
    throw e;
  }
}

async function findByPhone(db, phone) {
  const r = await db.query('SELECT id, password_hash FROM users WHERE phone = $1', [phone]);
  return r.rows[0] || null;
}

async function findById(db, id) {
  const r = await db.query(
    `SELECT id, phone, name, role, keeper_status, area, lat, lng, available, years_experience, created_at
     FROM users WHERE id = $1`,
    [id],
  );
  return r.rows[0] || null;
}

async function update(db, id, u) {
  const r = await db.query(
    `UPDATE users SET name = COALESCE($2, name), area = COALESCE($3, area), lat = COALESCE($4, lat),
       lng = COALESCE($5, lng), available = COALESCE($6, available), years_experience = COALESCE($7, years_experience)
     WHERE id = $1 RETURNING id`,
    [id, u.name ?? null, u.area ?? null, u.lat ?? null, u.lng ?? null, u.available ?? null, u.years ?? null],
  );
  return r.rows.length > 0;
}

async function remove(db, id) {
  await db.query('DELETE FROM users WHERE id = $1', [id]);
}

async function approvedKeepers(db) {
  const r = await db.query(
    `SELECT id, name, area, lat, lng, available, years_experience FROM users
     WHERE role = 'beekeeper' AND keeper_status = 'approved' ORDER BY id LIMIT 500`,
  );
  return r.rows;
}

async function keepersByStatus(db, status) {
  const r = await db.query(
    `SELECT id, phone, name, area, years_experience, keeper_status, created_at FROM users
     WHERE role = 'beekeeper' AND keeper_status = $1 ORDER BY id DESC LIMIT 200`,
    [status],
  );
  return r.rows;
}

async function setKeeperStatus(db, id, status) {
  const r = await db.query(
    "UPDATE users SET keeper_status = $2 WHERE id = $1 AND role = 'beekeeper' RETURNING id",
    [id, status],
  );
  return r.rows.length > 0;
}

async function latest(db, limit) {
  const r = await db.query(
    `SELECT id, phone, name, role, keeper_status, area, created_at FROM users ORDER BY id DESC LIMIT $1`,
    [limit],
  );
  return r.rows;
}

async function countByRole(db) {
  const r = await db.query('SELECT role, keeper_status, count(*) AS n FROM users GROUP BY role, keeper_status');
  return r.rows;
}

async function saveRefresh(db, { userId, hash, expiresAt }) {
  await db.query('INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)', [userId, hash, expiresAt]);
}

async function findRefresh(db, hash, now) {
  const r = await db.query(
    'SELECT id, user_id FROM refresh_tokens WHERE token_hash = $1 AND revoked = false AND expires_at > $2',
    [hash, now],
  );
  return r.rows[0] || null;
}

async function revokeRefresh(db, id) {
  const r = await db.query('UPDATE refresh_tokens SET revoked = true WHERE id = $1 AND revoked = false RETURNING id', [id]);
  return r.rows.length > 0; // false: somebody else used it first
}

async function revokeRefreshByHash(db, hash) {
  await db.query('UPDATE refresh_tokens SET revoked = true WHERE token_hash = $1', [hash]);
}

module.exports = {
  create, findByPhone, findById, update, remove, approvedKeepers, keepersByStatus, setKeeperStatus, latest, countByRole,
  saveRefresh, findRefresh, revokeRefresh, revokeRefreshByHash,
};
