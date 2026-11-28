'use strict';

// Notifications, surveys and administrators: small tables with simple questions.

async function notify(db, { userId, kind, title, body, refId }) {
  await db.query(
    'INSERT INTO notifications (user_id, kind, title, body, ref_id) VALUES ($1, $2, $3, $4, $5)',
    [userId, kind, title.slice(0, 120), body.slice(0, 300), refId ?? null],
  );
}

async function notifications(db, userId) {
  const r = await db.query(
    'SELECT id, kind, title, body, ref_id, is_read, created_at FROM notifications WHERE user_id = $1 ORDER BY id DESC LIMIT 60',
    [userId],
  );
  return r.rows;
}

async function unreadCount(db, userId) {
  const r = await db.query('SELECT count(*) AS n FROM notifications WHERE user_id = $1 AND is_read = false', [userId]);
  return Number(r.rows[0].n);
}

async function markAllRead(db, userId) {
  await db.query('UPDATE notifications SET is_read = true WHERE user_id = $1 AND is_read = false', [userId]);
}

async function saveSurvey(db, { userId, phase, answers, q1 }) {
  await db.query(
    `INSERT INTO surveys (user_id, phase, answers, q1) VALUES ($1, $2, $3, $4)
     ON CONFLICT (user_id, phase) DO UPDATE SET answers = $3, q1 = $4, created_at = now()`,
    [userId, phase, answers, q1],
  );
}

async function mySurveys(db, userId) {
  const r = await db.query('SELECT phase, created_at FROM surveys WHERE user_id = $1', [userId]);
  return r.rows;
}

async function surveyAnswers(db) {
  const r = await db.query('SELECT phase, answers FROM surveys LIMIT 5000');
  return r.rows;
}

async function adminCount(db) {
  const r = await db.query('SELECT count(*) AS n FROM admins');
  return Number(r.rows[0].n);
}

async function createAdmin(db, { username, passwordHash }) {
  await db.query(
    'INSERT INTO admins (username, password_hash, must_change) VALUES ($1, $2, true) ON CONFLICT (username) DO NOTHING',
    [username, passwordHash],
  );
}

async function adminByUsername(db, username) {
  const r = await db.query('SELECT id, password_hash, must_change FROM admins WHERE username = $1', [username]);
  return r.rows[0] || null;
}

async function adminById(db, id) {
  const r = await db.query('SELECT id, username, password_hash, must_change FROM admins WHERE id = $1', [id]);
  return r.rows[0] || null;
}

async function setAdminPassword(db, id, passwordHash) {
  await db.query('UPDATE admins SET password_hash = $2, must_change = false WHERE id = $1', [id, passwordHash]);
}

module.exports = {
  notify, notifications, unreadCount, markAllRead, saveSurvey, mySurveys, surveyAnswers,
  adminCount, createAdmin, adminByUsername, adminById, setAdminPassword,
};
