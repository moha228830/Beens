'use strict';

// The SQL for pesticide spray alerts and the keepers who say they protected their hives.

async function create(db, a) {
  const r = await db.query(
    `INSERT INTO alerts (user_id, area, location, lat, lng, spray_date, spray_time, pesticide, source, level, radius_km)
     VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11) RETURNING id`,
    [a.userId, a.area, a.location, a.lat, a.lng, a.sprayDate, a.sprayTime, a.pesticide, a.source, a.level, a.radiusKm],
  );
  return r.rows[0].id;
}

// The protection counts are read in their own queries and joined in the code: the same on SQLite and PostgreSQL.
async function withProtections(db, rows, userId) {
  const counts = await db.query('SELECT alert_id, count(*) AS n FROM alert_protections GROUP BY alert_id');
  const n = new Map(counts.rows.map((c) => [c.alert_id, Number(c.n)]));
  let mine = new Set();
  if (userId) {
    const m = await db.query('SELECT alert_id FROM alert_protections WHERE user_id = $1', [userId]);
    mine = new Set(m.rows.map((x) => x.alert_id));
  }
  return rows.map((a) => ({ ...a, protections: n.get(a.id) || 0, protected: mine.has(a.id) }));
}

async function upcoming(db, { today, userId }) {
  const r = await db.query(
    `SELECT id, area, location, lat, lng, spray_date, spray_time, pesticide, source, level, radius_km, created_at, user_id
     FROM alerts WHERE spray_date >= $1 ORDER BY spray_date, id LIMIT 100`,
    [today],
  );
  return withProtections(db, r.rows, userId);
}

async function latest(db, limit) {
  const r = await db.query(
    `SELECT id, area, location, spray_date, spray_time, pesticide, source, level, radius_km, created_at
     FROM alerts ORDER BY id DESC LIMIT $1`,
    [limit],
  );
  return withProtections(db, r.rows, null);
}

async function exists(db, id) {
  const r = await db.query('SELECT id FROM alerts WHERE id = $1', [id]);
  return r.rows.length > 0;
}

async function protect(db, alertId, userId) {
  try {
    await db.query('INSERT INTO alert_protections (alert_id, user_id) VALUES ($1, $2)', [alertId, userId]);
    return true;
  } catch (e) {
    if (e && e.code === '23505') return false; // already there
    throw e;
  }
}

async function unprotect(db, alertId, userId) {
  await db.query('DELETE FROM alert_protections WHERE alert_id = $1 AND user_id = $2', [alertId, userId]);
}

async function remove(db, id) {
  const r = await db.query('DELETE FROM alerts WHERE id = $1 RETURNING id', [id]);
  return r.rows.length > 0;
}

async function totals(db) {
  const a = await db.query('SELECT count(*) AS n FROM alerts');
  const p = await db.query('SELECT count(*) AS n FROM alert_protections');
  const c = await db.query('SELECT count(DISTINCT alert_id) AS n FROM alert_protections');
  const u = await db.query('SELECT count(*) AS n FROM alerts WHERE user_id IS NOT NULL');
  return { alerts: Number(a.rows[0].n), protections: Number(p.rows[0].n), covered: Number(c.rows[0].n), reported: Number(u.rows[0].n) };
}

module.exports = { create, upcoming, latest, exists, protect, unprotect, remove, totals };
