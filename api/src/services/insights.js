'use strict';
const { HttpError } = require('../errors');
const { distanceKm, kuwaitToday } = require('../geo');
const users = require('../repos/users');
const requests = require('../repos/requests');
const alerts = require('../repos/alerts');
const posts = require('../repos/posts');
const misc = require('../repos/misc');
const shape = require('./shape');

// The home screen, the notifications, the surveys, and the research numbers (hypotheses F1 to F4) computed from the real data.
const pct = (part, whole) => (whole > 0 ? Math.round((part / whole) * 100) : null);

async function research(db, now = Date.now()) {
  // F1 and F2 (awareness): the same survey before and after using the app.
  const answers = (await misc.surveyAnswers(db)).map((s) => {
    let a = [];
    try { a = JSON.parse(s.answers); } catch { a = []; }
    return { phase: s.phase, a: Array.isArray(a) ? a : [] };
  });
  const phase = (p) => answers.filter((s) => s.phase === p);
  const share = (rows, q, option) => pct(rows.filter((s) => s.a[q] === option).length, rows.length);
  const before = phase('before');
  const after = phase('after');

  const byTS = await requests.countByTypeStatus(db);
  const count = (type, statuses) => byTS
    .filter((r) => r.type === type && (!statuses || statuses.includes(r.status)))
    .reduce((s, r) => s + Number(r.n), 0);

  const alertTotals = await alerts.totals(db);

  // F3: apiary requests in each of the last four weeks (oldest first), worked out in the code (same on SQLite and PostgreSQL).
  const since = new Date(now - 28 * 86_400_000);
  const weeks = [0, 0, 0, 0];
  let hives = 0;
  for (const r of await requests.apiariesSince(db, since)) {
    const ageDays = (now - new Date(r.created_at).getTime()) / 86_400_000;
    const w = 3 - Math.min(3, Math.floor(ageDays / 7));
    weeks[w] += 1;
    hives += Number(r.hives) || 0;
  }

  const cats = Object.fromEntries((await posts.countByCategory(db)).map((r) => [r.category, Number(r.n)]));
  const tries = await posts.triesTotal(db);
  const people = await users.countByRole(db);
  const peopleCount = (role, status) => people
    .filter((p) => p.role === role && (!status || p.keeper_status === status))
    .reduce((s, p) => s + Number(p.n), 0);

  return {
    participants: {
      citizens: peopleCount('citizen'),
      keepersApproved: peopleCount('beekeeper', 'approved'),
      keepersPending: peopleCount('beekeeper', 'pending'),
      surveysBefore: before.length,
      surveysAfter: after.length,
    },
    f1: {
      killBefore: share(before, 0, 0),
      killAfter: share(after, 0, 0),
      callKeeperBefore: share(before, 0, 2),
      callKeeperAfter: share(after, 0, 2),
      rescueRequests: count('rescue'),
      rescuesDone: count('rescue', ['done']),
    },
    f2: {
      alerts: alertTotals.alerts,
      reportedByCommunity: alertTotals.reported,
      protections: alertTotals.protections,
      alertsCoveredPct: pct(alertTotals.covered, alertTotals.alerts),
      knowsPesticideRiskBefore: share(before, 2, 0),
      knowsPesticideRiskAfter: share(after, 2, 0),
    },
    f3: {
      weeks,
      apiaryRequests: count('apiary', ['pending', 'accepted', 'on_the_way', 'done']),
      apiariesDone: count('apiary', ['done']),
      hivesRequested4w: hives,
      acceptApiaryBefore: share(before, 3, 0),
      acceptApiaryAfter: share(after, 3, 0),
    },
    f4: {
      sustainabilityPosts: cats.sustainability || 0,
      researchPosts: cats.research || 0,
      experiencePosts: cats.experience || 0,
      questions: cats.question || 0,
      tries: tries.tries,
      peopleWhoTried: tries.people,
    },
  };
}

function insightService({ db }) {
  async function me(userId) {
    const u = await users.findById(db, userId);
    if (!u) throw new HttpError(401, 'unauthenticated', 'this account no longer exists');
    return { ...u, lat: u.lat == null ? null : Number(u.lat), lng: u.lng == null ? null : Number(u.lng) };
  }

  async function keepers(viewer) {
    const done = Object.fromEntries((await requests.doneByKeeper(db)).map((r) => [r.keeper_id, Number(r.n)]));
    return (await users.approvedKeepers(db))
      .filter((k) => k.id !== viewer.id)
      .map((k) => ({
        id: k.id,
        name: k.name,
        area: k.area,
        available: shape.bool(k.available),
        yearsExperience: Number(k.years_experience) || 0,
        rescues: done[k.id] || 0,
        distanceKm: distanceKm(viewer, { lat: k.lat == null ? null : Number(k.lat), lng: k.lng == null ? null : Number(k.lng) }),
        sameArea: k.area === viewer.area,
      }))
      .sort((a, b) => (b.sameArea - a.sameArea) || ((a.distanceKm ?? 999) - (b.distanceKm ?? 999)));
  }

  return {
    research: () => research(db),

    async home(userId) {
      const u = await me(userId);
      const byTS = await requests.countByTypeStatus(db);
      const sum = (type, statuses) => byTS
        .filter((r) => r.type === type && statuses.includes(r.status)).reduce((s, r) => s + Number(r.n), 0);
      const upcoming = (await alerts.upcoming(db, { today: kuwaitToday(), userId })).map((a) => shape.alert(a, u));
      const near = upcoming.filter((a) => a.area === u.area || (a.distanceKm != null && a.distanceKm <= 30));
      const people = await users.countByRole(db);
      return {
        stats: {
          rescued: sum('rescue', ['done']),
          apiaries: sum('apiary', ['done']),
          keepers: people.filter((p) => p.role === 'beekeeper' && p.keeper_status === 'approved').reduce((s, p) => s + Number(p.n), 0),
        },
        nextAlert: near[0] || upcoming[0] || null,
        alertsCount: upcoming.length,
        keepers: (await keepers(u)).slice(0, 10),
        unread: await misc.unreadCount(db, userId),
      };
    },

    async keepers(userId) {
      return keepers(await me(userId));
    },

    async notifications(userId) {
      return (await misc.notifications(db, userId)).map(shape.notification);
    },

    async readAll(userId) {
      await misc.markAllRead(db, userId);
    },

    async saveSurvey(userId, { phase, answers }) {
      await me(userId);
      await misc.saveSurvey(db, { userId, phase, answers: JSON.stringify(answers), q1: answers[0] });
    },
  };
}

module.exports = { insightService, research };
