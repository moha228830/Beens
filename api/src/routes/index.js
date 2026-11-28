'use strict';
const express = require('express');
const rateLimit = require('express-rate-limit');
const s = require('./schemas');

// HTTP only: read and validate the request, call a service, answer. The rules live in services/, the SQL in repos/.
const h = (fn) => (req, res, next) => Promise.resolve().then(() => fn(req, res)).catch(next);
const tries = () => rateLimit({ windowMs: 15 * 60_000, limit: 20, standardHeaders: 'draft-7', legacyHeaders: false });
const writes = () => rateLimit({ windowMs: 60_000, limit: 30, standardHeaders: 'draft-7', legacyHeaders: false });

function authRoutes({ accounts }) {
  const r = express.Router();
  const limit = tries();
  r.post('/register', limit, h(async (req, res) => res.status(201).json(await accounts.register(s.register.parse(req.body)))));
  r.post('/login', limit, h(async (req, res) => res.json(await accounts.login(s.login.parse(req.body)))));
  r.post('/refresh', rateLimit({ windowMs: 15 * 60_000, limit: 120, standardHeaders: 'draft-7', legacyHeaders: false }),
    h(async (req, res) => res.json(await accounts.refresh(s.refresh.parse(req.body)))));
  r.post('/logout', h(async (req, res) => { await accounts.logout(s.refresh.parse(req.body)); res.status(204).end(); }));
  return r;
}

// Everything below needs a signed-in user (requireAuth is applied where this router is mounted).
function userRoutes({ accounts, requests, alerts, community, insights }) {
  const r = express.Router();
  const w = writes();

  r.get('/me', h(async (req, res) => res.json(await accounts.me(req.user.id))));
  r.patch('/me', h(async (req, res) => res.json(await accounts.updateMe(req.user.id, s.updateMe.parse(req.body)))));
  r.post('/me/delete', tries(), h(async (req, res) => { await accounts.deleteMe(req.user.id, s.deleteMe.parse(req.body)); res.status(204).end(); }));

  r.get('/home', h(async (req, res) => res.json(await insights.home(req.user.id))));
  r.get('/keepers', h(async (req, res) => res.json({ keepers: await insights.keepers(req.user.id) })));
  r.get('/research', h(async (_req, res) => res.json(await insights.research())));
  r.get('/notifications', h(async (req, res) => res.json({ notifications: await insights.notifications(req.user.id) })));
  r.post('/notifications/read-all', h(async (req, res) => { await insights.readAll(req.user.id); res.status(204).end(); }));
  r.post('/surveys', w, h(async (req, res) => { await insights.saveSurvey(req.user.id, s.survey.parse(req.body)); res.status(204).end(); }));

  r.post('/requests', w, h(async (req, res) => res.status(201).json(await requests.create(req.user.id, s.newRequest.parse(req.body)))));
  r.get('/requests/mine', h(async (req, res) => res.json({ requests: await requests.mine(req.user.id) })));
  r.get('/requests/:id', h(async (req, res) => res.json(await requests.get(req.user.id, s.id.parse(req.params.id)))));
  r.post('/requests/:id/cancel', h(async (req, res) => { await requests.cancel(req.user.id, s.id.parse(req.params.id)); res.status(204).end(); }));
  r.post('/requests/:id/accept', h(async (req, res) => res.json(await requests.accept(req.user.id, s.id.parse(req.params.id)))));
  r.post('/requests/:id/decline', h(async (req, res) => { await requests.decline(req.user.id, s.id.parse(req.params.id)); res.status(204).end(); }));
  r.post('/requests/:id/advance', h(async (req, res) => res.json(await requests.advance(req.user.id, s.id.parse(req.params.id)))));
  r.get('/keeper/incoming', h(async (req, res) => res.json({ requests: await requests.incoming(req.user.id) })));
  r.get('/keeper/tasks', h(async (req, res) => res.json({ requests: await requests.tasks(req.user.id) })));

  r.get('/alerts', h(async (req, res) => res.json({ alerts: await alerts.list(req.user.id) })));
  r.post('/alerts', w, h(async (req, res) => res.status(201).json(await alerts.create(req.user.id, s.newAlert.parse(req.body)))));
  r.post('/alerts/:id/protect', h(async (req, res) => res.json(await alerts.toggleProtect(req.user.id, s.id.parse(req.params.id)))));

  r.get('/posts', h(async (req, res) => res.json({ posts: await community.list(req.user.id, s.postPage.parse(req.query)) })));
  r.post('/posts', w, h(async (req, res) => res.status(201).json(await community.create(req.user.id, s.newPost.parse(req.body)))));
  r.get('/posts/:id', h(async (req, res) => res.json(await community.get(req.user.id, s.id.parse(req.params.id)))));
  r.delete('/posts/:id', h(async (req, res) => { await community.remove(req.user.id, s.id.parse(req.params.id)); res.status(204).end(); }));
  r.post('/posts/:id/like', h(async (req, res) => res.json(await community.like(req.user.id, s.id.parse(req.params.id)))));
  r.post('/posts/:id/try', h(async (req, res) => res.json(await community.tried(req.user.id, s.id.parse(req.params.id)))));
  r.post('/posts/:id/comments', w, h(async (req, res) => res.status(201).json({
    comments: await community.comment(req.user.id, s.id.parse(req.params.id), s.newComment.parse(req.body)),
  })));

  return r;
}

function adminRoutes({ admin, requireAdmin }) {
  const r = express.Router();
  r.post('/login', tries(), h(async (req, res) => res.json(await admin.login(s.adminLogin.parse(req.body)))));
  r.use(requireAdmin);
  r.post('/password', tries(), h(async (req, res) => { await admin.changePassword(req.admin.id, s.adminPassword.parse(req.body)); res.status(204).end(); }));
  r.get('/overview', h(async (req, res) => res.json(await admin.overview(req.admin.id))));
  r.get('/keepers', h(async (req, res) => res.json({ keepers: await admin.keepers(req.admin.id, s.keeperStatus.parse(req.query).status) })));
  r.post('/keepers/:id/approve', h(async (req, res) => { await admin.decideKeeper(req.admin.id, s.id.parse(req.params.id), true); res.status(204).end(); }));
  r.post('/keepers/:id/reject', h(async (req, res) => { await admin.decideKeeper(req.admin.id, s.id.parse(req.params.id), false); res.status(204).end(); }));
  r.get('/users', h(async (req, res) => res.json({ users: await admin.users(req.admin.id) })));
  r.get('/requests', h(async (req, res) => res.json({ requests: await admin.requests(req.admin.id) })));
  r.get('/alerts', h(async (req, res) => res.json({ alerts: await admin.alerts(req.admin.id) })));
  r.delete('/alerts/:id', h(async (req, res) => { await admin.removeAlert(req.admin.id, s.id.parse(req.params.id)); res.status(204).end(); }));
  r.get('/demo', h(async (req, res) => res.json(await admin.demoStatus(req.admin.id))));
  r.post('/demo', h(async (req, res) => res.json(await admin.addDemo(req.admin.id))));
  r.delete('/demo', h(async (req, res) => res.json(await admin.removeDemo(req.admin.id))));
  r.delete('/posts/:id', h(async (req, res) => { await admin.removePost(req.admin.id, s.id.parse(req.params.id)); res.status(204).end(); }));
  return r;
}

module.exports = { authRoutes, userRoutes, adminRoutes };
