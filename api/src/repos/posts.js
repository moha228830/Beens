'use strict';

// The SQL for the community: posts, likes, "I tried it", comments. Counts are read in their own grouped queries and joined in
// the code, so the same SQL runs on SQLite (sandbox) and PostgreSQL (server).

async function withCounts(db, rows, userId) {
  if (rows.length === 0) return rows;
  const group = async (sql) => new Map((await db.query(sql)).rows.map((x) => [x.post_id, Number(x.n)]));
  const likes = await group('SELECT post_id, count(*) AS n FROM post_likes GROUP BY post_id');
  const tries = await group('SELECT post_id, count(*) AS n FROM post_tries GROUP BY post_id');
  const comments = await group('SELECT post_id, count(*) AS n FROM comments GROUP BY post_id');
  const liked = new Set((await db.query('SELECT post_id FROM post_likes WHERE user_id = $1', [userId])).rows.map((x) => x.post_id));
  const tried = new Set((await db.query('SELECT post_id FROM post_tries WHERE user_id = $1', [userId])).rows.map((x) => x.post_id));
  return rows.map((p) => ({
    ...p, likes: likes.get(p.id) || 0, tries: tries.get(p.id) || 0, comments: comments.get(p.id) || 0,
    liked: liked.has(p.id), tried: tried.has(p.id),
  }));
}

async function list(db, { userId, limit, before }) {
  const r = await db.query(
    `SELECT p.id, p.category, p.title, p.body, p.metric, p.before_value, p.after_value, p.created_at, p.user_id,
       u.name AS author, u.role AS author_role, u.keeper_status AS author_status, u.area AS author_area
     FROM posts p JOIN users u ON u.id = p.user_id
     WHERE p.id < $2 ORDER BY p.id DESC LIMIT $1`,
    [limit, before],
  );
  return withCounts(db, r.rows, userId);
}

async function listByCategory(db, { userId, category, limit, before }) {
  const r = await db.query(
    `SELECT p.id, p.category, p.title, p.body, p.metric, p.before_value, p.after_value, p.created_at, p.user_id,
       u.name AS author, u.role AS author_role, u.keeper_status AS author_status, u.area AS author_area
     FROM posts p JOIN users u ON u.id = p.user_id
     WHERE p.category = $1 AND p.id < $3 ORDER BY p.id DESC LIMIT $2`,
    [category, limit, before],
  );
  return withCounts(db, r.rows, userId);
}

async function get(db, { id, userId }) {
  const r = await db.query(
    `SELECT p.id, p.category, p.title, p.body, p.metric, p.before_value, p.after_value, p.created_at, p.user_id,
       u.name AS author, u.role AS author_role, u.keeper_status AS author_status, u.area AS author_area
     FROM posts p JOIN users u ON u.id = p.user_id WHERE p.id = $1`,
    [id],
  );
  if (!r.rows[0]) return null;
  return (await withCounts(db, r.rows, userId))[0];
}

async function create(db, p) {
  const r = await db.query(
    `INSERT INTO posts (user_id, category, title, body, metric, before_value, after_value)
     VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING id`,
    [p.userId, p.category, p.title, p.body, p.metric, p.before, p.after],
  );
  return r.rows[0].id;
}

async function ownerOf(db, id) {
  const r = await db.query('SELECT user_id FROM posts WHERE id = $1', [id]);
  return r.rows[0] ? r.rows[0].user_id : null;
}

async function remove(db, id) {
  const r = await db.query('DELETE FROM posts WHERE id = $1 RETURNING id', [id]);
  return r.rows.length > 0;
}

async function removeOwned(db, id, userId) {
  const r = await db.query('DELETE FROM posts WHERE id = $1 AND user_id = $2 RETURNING id', [id, userId]);
  return r.rows.length > 0;
}

async function addLike(db, postId, userId) {
  try {
    await db.query('INSERT INTO post_likes (post_id, user_id) VALUES ($1, $2)', [postId, userId]);
    return true;
  } catch (e) {
    if (e && e.code === '23505') return false; // already there
    throw e;
  }
}

async function removeLike(db, postId, userId) {
  await db.query('DELETE FROM post_likes WHERE post_id = $1 AND user_id = $2', [postId, userId]);
}

async function addTry(db, postId, userId) {
  try {
    await db.query('INSERT INTO post_tries (post_id, user_id) VALUES ($1, $2)', [postId, userId]);
    return true;
  } catch (e) {
    if (e && e.code === '23505') return false; // already there
    throw e;
  }
}

async function removeTry(db, postId, userId) {
  await db.query('DELETE FROM post_tries WHERE post_id = $1 AND user_id = $2', [postId, userId]);
}

async function comments(db, postId) {
  const r = await db.query(
    `SELECT c.id, c.text, c.created_at, c.user_id, u.name AS author, u.role AS author_role, u.keeper_status AS author_status
     FROM comments c JOIN users u ON u.id = c.user_id WHERE c.post_id = $1 ORDER BY c.id LIMIT 200`,
    [postId],
  );
  return r.rows;
}

async function addComment(db, { postId, userId, text }) {
  const r = await db.query('INSERT INTO comments (post_id, user_id, text) VALUES ($1, $2, $3) RETURNING id', [postId, userId, text]);
  return r.rows[0].id;
}

async function countByCategory(db) {
  const r = await db.query('SELECT category, count(*) AS n FROM posts GROUP BY category');
  return r.rows;
}

async function triesTotal(db) {
  const r = await db.query('SELECT count(*) AS n FROM post_tries');
  const u = await db.query('SELECT count(DISTINCT user_id) AS n FROM post_tries');
  return { tries: Number(r.rows[0].n), people: Number(u.rows[0].n) };
}

module.exports = {
  list, listByCategory, get, create, ownerOf, remove, removeOwned, addLike, removeLike, addTry, removeTry,
  comments, addComment, countByCategory, triesTotal,
};
