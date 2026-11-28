'use strict';
const { HttpError } = require('../errors');
const { distanceKm, kuwaitToday } = require('../geo');
const users = require('../repos/users');
const alerts = require('../repos/alerts');
const misc = require('../repos/misc');
const shape = require('./shape');

// Spray alerts. Anyone signed in may report one; the danger level follows the kind of pesticide (the reporter does not choose it);
// approved keepers near it are told at once. Only beekeepers can mark that they protected their hives.
const LEVEL = { insecticide: 'high', mosquito_fog: 'high', fungicide: 'medium', herbicide: 'low' };
const PESTICIDE_AR = { insecticide: 'مبيد حشري', mosquito_fog: 'رش ضبابي للبعوض', fungicide: 'مبيد فطري', herbicide: 'مبيد أعشاب' };
const NOTIFY_EXTRA_KM = 15;

function alertService({ db }) {
  async function me(userId) {
    const u = await users.findById(db, userId);
    if (!u) throw new HttpError(401, 'unauthenticated', 'this account no longer exists');
    return { ...u, lat: u.lat == null ? null : Number(u.lat), lng: u.lng == null ? null : Number(u.lng) };
  }

  return {
    async list(userId) {
      const u = await me(userId);
      return (await alerts.upcoming(db, { today: kuwaitToday(), userId })).map((a) => shape.alert(a, u));
    },

    async create(userId, input) {
      const u = await me(userId);
      const today = kuwaitToday();
      const latest = kuwaitToday(Date.now() + 60 * 86_400_000);
      if (input.sprayDate < today || input.sprayDate > latest) {
        throw new HttpError(400, 'bad_date', 'the spray date must be today or within the next 60 days');
      }
      const level = LEVEL[input.pesticide];
      const id = await alerts.create(db, { ...input, userId, level });
      const keepers = await users.approvedKeepers(db);
      const reach = input.radiusKm + NOTIFY_EXTRA_KM;
      for (const k of keepers) {
        if (k.id === userId) continue;
        const d = distanceKm({ lat: input.lat, lng: input.lng }, { lat: k.lat, lng: k.lng });
        if (d == null ? k.area !== input.area : d > reach) continue;
        await misc.notify(db, {
          userId: k.id,
          kind: 'alert',
          title: `تنبيه رش مبيدات في ${input.area}`,
          body: `${PESTICIDE_AR[input.pesticide]} يوم ${input.sprayDate} الساعة ${input.sprayTime} ضمن نطاق ${input.radiusKm} كم. احمِ خلاياك قبل الموعد.`,
          refId: id,
        });
      }
      const created = (await alerts.upcoming(db, { today, userId })).find((a) => a.id === id);
      return shape.alert(created, u);
    },

    async toggleProtect(userId, alertId) {
      const u = await me(userId);
      if (u.role !== 'beekeeper') throw new HttpError(403, 'not_a_keeper', 'only beekeepers protect hives');
      if (!(await alerts.exists(db, alertId))) throw new HttpError(404, 'not_found', 'no such alert');
      const added = await alerts.protect(db, alertId, userId);
      if (!added) await alerts.unprotect(db, alertId, userId);
      return { protected: added };
    },
  };
}

module.exports = { alertService, LEVEL };
