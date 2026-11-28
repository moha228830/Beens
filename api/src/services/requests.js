'use strict';
const { HttpError } = require('../errors');
const { distanceKm } = require('../geo');
const users = require('../repos/users');
const requests = require('../repos/requests');
const misc = require('../repos/misc');
const shape = require('./shape');

// Rescue and apiary requests: who may create, see, take and move them.
const NEXT = { accepted: 'on_the_way', on_the_way: 'done' };
const REACH_KM = 30; // keepers further than this are not told about a new request (when both locations are known)

const statusText = {
  accepted: (r) => (r.type === 'rescue' ? 'قَبِل نحّال طلبك وسيتواصل معك قريباً.' : 'قَبِل نحّال طلب المنحل وسيتواصل معك لزيارة الموقع.'),
  on_the_way: (r) => (r.type === 'rescue' ? 'النحّال في الطريق إليك الآن.' : 'بدأ النحّال تجهيز المنحل.'),
  done: (r) => (r.type === 'rescue' ? 'تم نقل النحل بأمان. شكراً لأنك أنقذت النحل بدل قتله! 🐝' : 'تم تركيب الخلايا. مبروك منحلك الجديد! 🐝'),
};

function requestService({ db }) {
  async function me(userId) {
    const u = await users.findById(db, userId);
    if (!u) throw new HttpError(401, 'unauthenticated', 'this account no longer exists');
    return u;
  }

  async function approvedKeeper(userId) {
    const u = await me(userId);
    if (u.role !== 'beekeeper') throw new HttpError(403, 'not_a_keeper', 'this is for beekeepers');
    if (u.keeper_status !== 'approved') throw new HttpError(403, 'keeper_not_approved', 'your beekeeper account is waiting for approval');
    return u;
  }

  const viewerOf = (u) => ({ id: u.id, lat: u.lat == null ? null : Number(u.lat), lng: u.lng == null ? null : Number(u.lng) });

  async function tellKeepers(r, ownerId) {
    const keepers = await users.approvedKeepers(db);
    const near = keepers.filter((k) => {
      if (k.id === ownerId || !shape.bool(k.available)) return false;
      const d = distanceKm({ lat: r.lat, lng: r.lng }, { lat: k.lat, lng: k.lng });
      return d == null ? k.area === r.area : d <= REACH_KM;
    });
    for (const k of near.slice(0, 50)) {
      await misc.notify(db, {
        userId: k.id,
        kind: 'incoming',
        title: r.type === 'rescue' ? `${r.urgent ? 'عاجل: ' : ''}طلب إنقاذ نحل في ${r.area}` : `طلب إنشاء منحل في ${r.area}`,
        body: r.type === 'rescue' ? `المكان: ${r.place}. افتح الطلبات لقبوله.` : `${r.hives || 1} خلايا في ${r.place}. افتح الطلبات لقبوله.`,
        refId: r.id,
      });
    }
  }

  return {
    async create(userId, input) {
      await me(userId);
      const id = await requests.create(db, { ...input, userId });
      await misc.notify(db, {
        userId,
        kind: 'request',
        title: 'تم استلام طلبك',
        body: input.type === 'rescue' ? 'أرسلنا طلب الإنقاذ إلى النحّالين القريبين منك.' : 'أرسلنا طلب المنحل إلى النحّالين في منطقتك.',
        refId: id,
      });
      await tellKeepers({ ...input, id }, userId);
      const u = await me(userId);
      return shape.request(await requests.getById(db, id), viewerOf(u));
    },

    async mine(userId) {
      const u = await me(userId);
      return (await requests.listForOwner(db, userId)).map((r) => shape.request(r, viewerOf(u)));
    },

    async get(userId, id) {
      const u = await me(userId);
      const r = await requests.getById(db, id);
      const waitingForKeepers = r && r.status === 'pending' && u.role === 'beekeeper' && u.keeper_status === 'approved';
      if (!r || !(r.user_id === userId || r.keeper_id === userId || waitingForKeepers)) {
        throw new HttpError(404, 'not_found', 'no such request');
      }
      return shape.request(r, viewerOf(u));
    },

    async cancel(userId, id) {
      const r = await requests.getById(db, id);
      if (!r || r.user_id !== userId) throw new HttpError(404, 'not_found', 'no such request');
      const done = await requests.cancel(db, id, userId);
      if (!done) throw new HttpError(409, 'not_cancellable', 'this request can no longer be cancelled');
      if (done.keeper_id) {
        await misc.notify(db, { userId: done.keeper_id, kind: 'cancelled', title: 'أُلغي طلب', body: `ألغى صاحب الطلب رقم ${id} طلبه.`, refId: id });
      }
    },

    async incoming(userId) {
      const k = await approvedKeeper(userId);
      const v = viewerOf(k);
      return (await requests.listWaiting(db, userId))
        .map((r) => shape.request(r, v))
        .filter((r) => r.distanceKm == null || r.distanceKm <= 60)
        .sort((a, b) => (b.urgent - a.urgent) || ((a.distanceKm ?? 999) - (b.distanceKm ?? 999)));
    },

    async tasks(userId) {
      const k = await approvedKeeper(userId);
      return (await requests.listForKeeper(db, userId)).map((r) => shape.request(r, viewerOf(k)));
    },

    async accept(userId, id) {
      const k = await approvedKeeper(userId);
      if (!shape.bool(k.available)) throw new HttpError(409, 'not_available', 'turn on availability first');
      const taken = await requests.accept(db, id, userId);
      if (!taken) {
        if (!(await requests.getById(db, id))) throw new HttpError(404, 'not_found', 'no such request');
        throw new HttpError(409, 'already_taken', 'this request was taken or cancelled');
      }
      const r = await requests.getById(db, id);
      await misc.notify(db, { userId: taken.user_id, kind: 'status', title: `${k.name} قَبِل طلبك`, body: statusText.accepted(r), refId: id });
      return shape.request(r, viewerOf(k));
    },

    async decline(userId, id) {
      await approvedKeeper(userId);
      if (!(await requests.getById(db, id))) throw new HttpError(404, 'not_found', 'no such request');
      await requests.decline(db, id, userId);
    },

    async advance(userId, id) {
      const k = await approvedKeeper(userId);
      const r = await requests.getById(db, id);
      if (!r || r.keeper_id !== userId) throw new HttpError(404, 'not_found', 'no such request');
      const to = NEXT[r.status];
      if (!to) throw new HttpError(409, 'no_next_step', 'this request has no next step');
      const moved = await requests.moveStatus(db, { id, keeperId: userId, from: r.status, to });
      if (!moved) throw new HttpError(409, 'changed', 'the request changed, reload it');
      const after = await requests.getById(db, id);
      await misc.notify(db, { userId: r.user_id, kind: 'status', title: 'تحديث على طلبك', body: statusText[to](after), refId: id });
      return shape.request(after, viewerOf(k));
    },
  };
}

module.exports = { requestService };
