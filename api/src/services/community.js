'use strict';
const { HttpError } = require('../errors');
const users = require('../repos/users');
const posts = require('../repos/posts');
const misc = require('../repos/misc');
const shape = require('./shape');

// The beekeepers' community: posts (experiences, research, questions, sustainability solutions), likes, "I tried it", comments.
const MAX_ID = 2147483647;

function communityService({ db }) {
  async function me(userId) {
    const u = await users.findById(db, userId);
    if (!u) throw new HttpError(401, 'unauthenticated', 'this account no longer exists');
    return u;
  }

  async function mustExist(id, userId) {
    const p = await posts.get(db, { id, userId });
    if (!p) throw new HttpError(404, 'not_found', 'no such post');
    return p;
  }

  return {
    async list(userId, { category, limit, before }) {
      const b = before || MAX_ID;
      const rows = category
        ? await posts.listByCategory(db, { userId, category, limit, before: b })
        : await posts.list(db, { userId, limit, before: b });
      return rows.map((p) => shape.post(p, userId));
    },

    async get(userId, id) {
      const p = await mustExist(id, userId);
      return { post: shape.post(p, userId), comments: (await posts.comments(db, id)).map(shape.comment) };
    },

    async create(userId, input) {
      await me(userId);
      const id = await posts.create(db, { ...input, userId });
      return shape.post(await posts.get(db, { id, userId }), userId);
    },

    async remove(userId, id) {
      if (!(await posts.removeOwned(db, id, userId))) throw new HttpError(404, 'not_found', 'no such post');
    },

    async like(userId, id) {
      await mustExist(id, userId);
      const added = await posts.addLike(db, id, userId);
      if (!added) await posts.removeLike(db, id, userId);
      return shape.post(await posts.get(db, { id, userId }), userId);
    },

    async tried(userId, id) {
      const p = await mustExist(id, userId);
      if (p.category !== 'sustainability' && p.category !== 'research') {
        throw new HttpError(400, 'not_triable', 'only solutions and research can be tried');
      }
      const added = await posts.addTry(db, id, userId);
      if (!added) await posts.removeTry(db, id, userId);
      return shape.post(await posts.get(db, { id, userId }), userId);
    },

    async comment(userId, id, { text }) {
      const u = await me(userId);
      const p = await mustExist(id, userId);
      await posts.addComment(db, { postId: id, userId, text });
      if (p.user_id !== userId) {
        await misc.notify(db, { userId: p.user_id, kind: 'comment', title: 'تعليق جديد على مشاركتك', body: `${u.name}: ${text.slice(0, 120)}`, refId: id });
      }
      return (await posts.comments(db, id)).map(shape.comment);
    },
  };
}

module.exports = { communityService };
