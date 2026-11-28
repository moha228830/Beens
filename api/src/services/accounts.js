'use strict';
const crypto = require('node:crypto');
const { HttpError } = require('../errors');
const { hashPassword, verifyPassword, signToken } = require('../auth');
const users = require('../repos/users');
const misc = require('../repos/misc');
const shape = require('./shape');

// Registration and login with a phone number and a password. "No such account" and "wrong password" answer the same 401, so the
// API does not tell a stranger which numbers have accounts. A login gives a short access token (15 minutes) and a refresh token
// (30 days, stored only as a hash, used once: each refresh replaces it).
const REFRESH_DAYS = 30;
let dummyHash = null;
const dummy = () => (dummyHash ||= hashPassword('not-a-real-password-for-timing'));
const sha = (s) => crypto.createHash('sha256').update(s).digest('base64url');

function accountService({ db, secret }) {
  async function issue(userId) {
    const refreshToken = crypto.randomBytes(32).toString('base64url');
    const expiresAt = new Date(Date.now() + REFRESH_DAYS * 86_400_000);
    await users.saveRefresh(db, { userId, hash: sha(refreshToken), expiresAt });
    return { token: signToken(userId, secret), refreshToken, expiresIn: 900 };
  }

  async function current(userId) {
    const u = await users.findById(db, userId);
    if (!u) throw new HttpError(401, 'unauthenticated', 'this account no longer exists');
    return u;
  }

  return {
    current,

    async register(input) {
      const keeper = input.role === 'beekeeper';
      const made = await users.create(db, {
        phone: input.phone,
        name: input.name,
        passwordHash: await hashPassword(input.password),
        role: keeper ? 'beekeeper' : 'citizen',
        keeperStatus: keeper ? 'pending' : 'none',
        area: input.area,
        lat: input.lat ?? null,
        lng: input.lng ?? null,
        years: keeper ? input.yearsExperience ?? 0 : 0,
      });
      if (!made) throw new HttpError(409, 'phone_taken', 'an account with this phone number already exists');
      await misc.notify(db, {
        userId: made.id,
        kind: 'welcome',
        title: 'أهلاً بك في نحّال الكويت 🐝',
        body: keeper
          ? 'تم استلام طلب تسجيلك كنحّال، وسيراجعه المشرف قريباً. ستصلك الطلبات بعد الاعتماد.'
          : 'يمكنك الآن طلب إنقاذ النحل، أو إنشاء منحل، والمشاركة في مجتمع الرواد.',
      });
      return { ...(await issue(made.id)), user: shape.user(await current(made.id)) };
    },

    async login({ phone, password }) {
      const u = await users.findByPhone(db, phone);
      const ok = await verifyPassword(password, u ? u.password_hash : await dummy());
      if (!u || !ok) throw new HttpError(401, 'invalid_credentials', 'phone number or password is wrong');
      return { ...(await issue(u.id)), user: shape.user(await current(u.id)) };
    },

    async refresh({ refreshToken }) {
      const row = await users.findRefresh(db, sha(refreshToken), new Date());
      if (!row || !(await users.revokeRefresh(db, row.id))) {
        throw new HttpError(401, 'invalid_refresh', 'sign in again');
      }
      await current(row.user_id);
      return issue(row.user_id);
    },

    async logout({ refreshToken }) {
      await users.revokeRefreshByHash(db, sha(refreshToken));
    },

    async me(userId) {
      const u = await current(userId);
      return { user: shape.user(u), unread: await misc.unreadCount(db, userId), surveys: (await misc.mySurveys(db, userId)).map((s) => s.phase) };
    },

    async updateMe(userId, patch) {
      const u = await current(userId);
      if (patch.available !== undefined && u.role !== 'beekeeper') throw new HttpError(403, 'not_a_keeper', 'only beekeepers have availability');
      if (patch.yearsExperience !== undefined && u.role !== 'beekeeper') throw new HttpError(403, 'not_a_keeper', 'only beekeepers have experience');
      await users.update(db, userId, { ...patch, years: patch.yearsExperience });
      return { user: shape.user(await current(userId)) };
    },

    async deleteMe(userId, { password }) {
      const row = await users.findByPhone(db, (await current(userId)).phone);
      if (!row || !(await verifyPassword(password, row.password_hash))) throw new HttpError(401, 'invalid_credentials', 'the password is wrong');
      await users.remove(db, userId); // cascades: requests, posts, comments, notifications, surveys, tokens
    },
  };
}

module.exports = { accountService };
