'use strict';
const { HttpError } = require('../errors');
const { hashPassword, verifyPassword, signToken, verifyToken } = require('../auth');
const users = require('../repos/users');
const requests = require('../repos/requests');
const alerts = require('../repos/alerts');
const posts = require('../repos/posts');
const misc = require('../repos/misc');
const shape = require('./shape');
const { research } = require('./insights');
const demo = require('../seed');

// The supervisor's dashboard. Admin tokens are signed with a key derived from APP_SECRET that user tokens never use, so a
// user's token can never open an admin route (and the other way round).
const adminKey = (secret) => `${secret}:admin`;
const ADMIN_TTL = 8 * 3600;
let dummyHash = null;
const dummy = () => (dummyHash ||= hashPassword('not-a-real-password-for-timing'));

async function ensureFirstAdmin({ db, password }) {
  if (!password) return false;
  if ((await misc.adminCount(db)) > 0) return false;
  await misc.createAdmin(db, { username: 'admin', passwordHash: await hashPassword(password) });
  return true;
}

function requireAdmin(secret) {
  return (req, _res, next) => {
    const header = req.get('authorization') || '';
    const claims = header.startsWith('Bearer ') ? verifyToken(header.slice(7), adminKey(secret)) : null;
    if (!claims) return next(new HttpError(401, 'unauthenticated', 'an administrator token is required'));
    req.admin = { id: claims.sub };
    return next();
  };
}

function adminService({ db, secret, demoPassword = null }) {
  async function admin(id) {
    const a = await misc.adminById(db, id);
    if (!a) throw new HttpError(401, 'unauthenticated', 'this administrator no longer exists');
    return a;
  }

  async function notMustChange(id) {
    const a = await admin(id);
    if (shape.bool(a.must_change)) throw new HttpError(403, 'must_change_password', 'change the first password before anything else');
    return a;
  }

  return {
    async login({ username, password }) {
      const a = await misc.adminByUsername(db, username);
      const ok = await verifyPassword(password, a ? a.password_hash : await dummy());
      if (!a || !ok) throw new HttpError(401, 'invalid_credentials', 'username or password is wrong');
      return { token: signToken(a.id, adminKey(secret), ADMIN_TTL), mustChange: shape.bool(a.must_change) };
    },

    async changePassword(id, { current, next }) {
      const a = await admin(id);
      // The forced first change needs no current password: the caller just signed in with it to get this token.
      // Every later change asks for it again.
      if (!shape.bool(a.must_change) && !(await verifyPassword(current || '', a.password_hash))) {
        throw new HttpError(401, 'invalid_credentials', 'the current password is wrong');
      }
      if (await verifyPassword(next, a.password_hash)) throw new HttpError(400, 'same_password', 'choose a new password');
      await misc.setAdminPassword(db, id, await hashPassword(next));
    },

    async overview(id) {
      const a = await notMustChange(id);
      return { admin: { username: a.username }, research: await research(db) };
    },

    async keepers(id, status) {
      await notMustChange(id);
      return (await users.keepersByStatus(db, status)).map((u) => ({
        id: u.id, phone: u.phone, name: u.name, area: u.area, yearsExperience: Number(u.years_experience) || 0,
        status: u.keeper_status, createdAt: shape.iso(u.created_at),
      }));
    },

    async decideKeeper(id, keeperId, approve) {
      await notMustChange(id);
      if (!(await users.setKeeperStatus(db, keeperId, approve ? 'approved' : 'rejected'))) {
        throw new HttpError(404, 'not_found', 'no such beekeeper');
      }
      await misc.notify(db, {
        userId: keeperId,
        kind: 'keeper',
        title: approve ? 'تم اعتمادك كنحّال 🎉' : 'لم يُعتمد حسابك كنحّال',
        body: approve ? 'ستصلك الآن طلبات الإنقاذ والمناحل القريبة منك، وتنبيهات الرش في منطقتك.' : 'تواصل مع فريق المشروع لمعرفة السبب أو لإعادة التقديم.',
      });
    },

    async users(id) {
      await notMustChange(id);
      return (await users.latest(db, 200)).map((u) => ({
        id: u.id, phone: u.phone, name: u.name, role: u.role, keeperStatus: u.keeper_status, area: u.area, createdAt: shape.iso(u.created_at),
      }));
    },

    async requests(id) {
      await notMustChange(id);
      return (await requests.listAll(db, 200)).map((r) => ({
        id: r.id, type: r.type, status: r.status, place: r.place, area: r.area, urgent: shape.bool(r.urgent),
        hives: shape.num(r.hives), owner: r.owner_name, keeper: r.keeper_name, createdAt: shape.iso(r.created_at), updatedAt: shape.iso(r.updated_at),
      }));
    },

    async alerts(id) {
      await notMustChange(id);
      return (await alerts.latest(db, 200)).map((a) => ({
        id: a.id, area: a.area, location: a.location, sprayDate: shape.day(a.spray_date), sprayTime: a.spray_time, pesticide: a.pesticide,
        source: a.source, level: a.level, radiusKm: shape.num(a.radius_km), protections: shape.num(a.protections) || 0, createdAt: shape.iso(a.created_at),
      }));
    },

    async removeAlert(id, alertId) {
      await notMustChange(id);
      if (!(await alerts.remove(db, alertId))) throw new HttpError(404, 'not_found', 'no such alert');
    },

    // Demo data: added beside the real data (never changing it), and removable in one step.
    async demoStatus(id) {
      await notMustChange(id);
      return { present: await demo.hasDemo(db), password: demoPassword };
    },

    async addDemo(id) {
      await notMustChange(id);
      if (!demoPassword) throw new HttpError(409, 'demo_password_missing', 'set the DEMO_PASSWORD secret on the server first');
      return demo.seedDemo(db, demoPassword);
    },

    async removeDemo(id) {
      await notMustChange(id);
      return demo.removeDemo(db);
    },

    async removePost(id, postId) {
      await notMustChange(id);
      if (!(await posts.remove(db, postId))) throw new HttpError(404, 'not_found', 'no such post');
    },
  };
}

module.exports = { adminService, requireAdmin, ensureFirstAdmin, adminKey };
