'use strict';
const crypto = require('node:crypto');
const express = require('express');
const helmet = require('helmet');
const rateLimit = require('express-rate-limit');
const { requireAuth } = require('./auth');
const { notFound, errorHandler } = require('./errors');
const { authRoutes, userRoutes, adminRoutes } = require('./routes');
const { accountService } = require('./services/accounts');
const { requestService } = require('./services/requests');
const { alertService } = require('./services/alerts');
const { communityService } = require('./services/community');
const { insightService } = require('./services/insights');
const { adminService, requireAdmin } = require('./services/admin');

// The app is built from its parts (config, db) so a test builds it with a fake database and nothing else.
// Layers, top to bottom: routes (HTTP) -> services (rules) -> repos (SQL). Each one knows only the one below it.
function createApp({ config, db }) {
  const services = {
    accounts: accountService({ db, secret: config.secret }),
    requests: requestService({ db }),
    alerts: alertService({ db }),
    community: communityService({ db }),
    insights: insightService({ db }),
  };
  const admin = adminService({ db, secret: config.secret, demoPassword: config.demoPassword });
  const app = express();
  app.disable('x-powered-by');
  app.set('trust proxy', 1); // exactly one proxy in front (Caddy): the client address is the one it saw

  app.use((req, res, next) => { // a request id in every response and every log line
    req.id = crypto.randomUUID();
    res.set('X-Request-Id', req.id);
    next();
  });
  app.use(helmet());
  app.use(rateLimit({ windowMs: 60_000, limit: config.rateLimitPerMinute, standardHeaders: 'draft-7', legacyHeaders: false }));
  app.use(express.json({ limit: '100kb', strict: true }));

  if (config.corsOrigins.length > 0) { // a mobile app needs no CORS; a browser app on another origin needs an explicit allow-list
    app.use((req, res, next) => {
      const origin = req.get('origin');
      if (origin && config.corsOrigins.includes(origin)) {
        res.set('Access-Control-Allow-Origin', origin);
        res.set('Vary', 'Origin');
        res.set('Access-Control-Allow-Headers', 'authorization, content-type');
        res.set('Access-Control-Allow-Methods', 'GET, POST, PATCH, DELETE');
      }
      if (req.method === 'OPTIONS') return res.status(204).end();
      return next();
    });
  }

  app.get('/healthz', (_req, res) => res.json({ ok: true })); // the process is up (the platform asks this after a deploy)
  app.get('/readyz', async (_req, res) => { // the database answers
    try {
      await db.query('SELECT 1');
      res.json({ ok: true });
    } catch {
      res.status(503).json({ error: { code: 'unavailable', message: 'the database is not reachable' } });
    }
  });

  app.use('/api/auth', authRoutes(services));
  app.use('/api/admin', adminRoutes({ admin, requireAdmin: requireAdmin(config.secret) }));
  app.use('/api', requireAuth(config.secret), userRoutes(services));

  if (config.webDir) app.use(express.static(config.webDir, { index: 'index.html', maxAge: '1h' })); // the admin dashboard

  app.use(notFound);
  app.use(errorHandler);
  return app;
}

module.exports = { createApp };
