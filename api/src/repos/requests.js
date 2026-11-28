'use strict';

// The SQL for rescue and apiary requests. A request is read by its owner, by the keeper who took it, or (while it waits) by an
// approved keeper; the service decides who, these functions only answer the question asked.

async function create(db, r) {
  const res = await db.query(
    `INSERT INTO requests (user_id, type, place, size, area, address, lat, lng, phone, notes, urgent,
       hives, space_m2, shade, water, far_from_spray, purposes)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17) RETURNING id`,
    [r.userId, r.type, r.place, r.size, r.area, r.address, r.lat, r.lng, r.phone, r.notes, r.urgent,
      r.hives, r.spaceM2, r.shade, r.water, r.farFromSpray, r.purposes],
  );
  return res.rows[0].id;
}

async function getById(db, id) {
  const res = await db.query(
    `SELECT r.id, r.type, r.status, r.place, r.size, r.area, r.address, r.lat, r.lng, r.phone, r.notes, r.urgent,
       r.hives, r.space_m2, r.shade, r.water, r.far_from_spray, r.purposes, r.created_at, r.updated_at,
       r.user_id, r.keeper_id, u.name AS owner_name, k.name AS keeper_name, k.phone AS keeper_phone,
       k.years_experience AS keeper_years, k.lat AS keeper_lat, k.lng AS keeper_lng
     FROM requests r JOIN users u ON u.id = r.user_id LEFT JOIN users k ON k.id = r.keeper_id
     WHERE r.id = $1`,
    [id],
  );
  return res.rows[0] || null;
}

async function listForOwner(db, userId) {
  const res = await db.query(
    `SELECT r.id, r.type, r.status, r.place, r.size, r.area, r.address, r.lat, r.lng, r.phone, r.notes, r.urgent,
       r.hives, r.space_m2, r.shade, r.water, r.far_from_spray, r.purposes, r.created_at, r.updated_at,
       r.user_id, r.keeper_id, u.name AS owner_name, k.name AS keeper_name, k.phone AS keeper_phone,
       k.years_experience AS keeper_years, k.lat AS keeper_lat, k.lng AS keeper_lng
     FROM requests r JOIN users u ON u.id = r.user_id LEFT JOIN users k ON k.id = r.keeper_id
     WHERE r.user_id = $1 ORDER BY r.id DESC LIMIT 100`,
    [userId],
  );
  return res.rows;
}

async function listForKeeper(db, keeperId) {
  const res = await db.query(
    `SELECT r.id, r.type, r.status, r.place, r.size, r.area, r.address, r.lat, r.lng, r.phone, r.notes, r.urgent,
       r.hives, r.space_m2, r.shade, r.water, r.far_from_spray, r.purposes, r.created_at, r.updated_at,
       r.user_id, r.keeper_id, u.name AS owner_name, k.name AS keeper_name, k.phone AS keeper_phone,
       k.years_experience AS keeper_years, k.lat AS keeper_lat, k.lng AS keeper_lng
     FROM requests r JOIN users u ON u.id = r.user_id LEFT JOIN users k ON k.id = r.keeper_id
     WHERE r.keeper_id = $1 ORDER BY r.id DESC LIMIT 100`,
    [keeperId],
  );
  return res.rows;
}

async function listWaiting(db, keeperId) {
  const res = await db.query(
    `SELECT r.id, r.type, r.status, r.place, r.size, r.area, r.address, r.lat, r.lng, r.phone, r.notes, r.urgent,
       r.hives, r.space_m2, r.shade, r.water, r.far_from_spray, r.purposes, r.created_at, r.updated_at,
       r.user_id, r.keeper_id, u.name AS owner_name
     FROM requests r JOIN users u ON u.id = r.user_id
     WHERE r.status = 'pending' AND r.user_id <> $1
     ORDER BY r.id DESC LIMIT 300`,
    [keeperId],
  );
  const declined = await db.query('SELECT request_id FROM request_declines WHERE keeper_id = $1', [keeperId]);
  const skip = new Set(declined.rows.map((d) => d.request_id));
  return res.rows.filter((r) => !skip.has(r.id)).slice(0, 200);
}

async function listAll(db, limit) {
  const res = await db.query(
    `SELECT r.id, r.type, r.status, r.place, r.area, r.urgent, r.hives, r.created_at, r.updated_at,
       u.name AS owner_name, k.name AS keeper_name
     FROM requests r JOIN users u ON u.id = r.user_id LEFT JOIN users k ON k.id = r.keeper_id
     ORDER BY r.id DESC LIMIT $1`,
    [limit],
  );
  return res.rows;
}

// The first keeper to accept wins: the row changes only while it is still waiting.
async function accept(db, id, keeperId) {
  const res = await db.query(
    `UPDATE requests SET status = 'accepted', keeper_id = $2, updated_at = now()
     WHERE id = $1 AND status = 'pending' AND user_id <> $2 RETURNING id, user_id`,
    [id, keeperId],
  );
  return res.rows[0] || null;
}

async function decline(db, id, keeperId) {
  await db.query('INSERT INTO request_declines (request_id, keeper_id) VALUES ($1, $2) ON CONFLICT DO NOTHING', [id, keeperId]);
}

async function moveStatus(db, { id, keeperId, from, to }) {
  const res = await db.query(
    `UPDATE requests SET status = $3, updated_at = now()
     WHERE id = $1 AND keeper_id = $2 AND status = $4 RETURNING id, user_id`,
    [id, keeperId, to, from],
  );
  return res.rows[0] || null;
}

async function cancel(db, id, userId) {
  const res = await db.query(
    `UPDATE requests SET status = 'cancelled', updated_at = now()
     WHERE id = $1 AND user_id = $2 AND (status = 'pending' OR status = 'accepted') RETURNING id, keeper_id`,
    [id, userId],
  );
  return res.rows[0] || null;
}

async function countByTypeStatus(db) {
  const res = await db.query('SELECT type, status, count(*) AS n FROM requests GROUP BY type, status');
  return res.rows;
}

async function doneByKeeper(db) {
  const res = await db.query("SELECT keeper_id, count(*) AS n FROM requests WHERE status = 'done' GROUP BY keeper_id");
  return res.rows;
}

async function apiariesSince(db, since) {
  const res = await db.query(
    "SELECT created_at, hives FROM requests WHERE type = 'apiary' AND status <> 'cancelled' AND created_at >= $1",
    [since],
  );
  return res.rows;
}

module.exports = {
  create, getById, listForOwner, listForKeeper, listWaiting, listAll, accept, decline, moveStatus, cancel,
  countByTypeStatus, doneByKeeper, apiariesSince,
};
