'use strict';
const { z } = require('zod');

// Every setting is read and checked here, once, at start. A missing secret stops the process: it never runs half-configured.
// There is no default for a secret. The platform puts DATABASE_URL and APP_SECRET in the environment; you never type them.
const schema = z.object({
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  DATABASE_URL: z.string().min(10),
  APP_SECRET: z.string().min(32),
  CORS_ORIGINS: z.string().default(''), // comma separated allow-list; empty = no cross-origin browser access
  RATE_LIMIT_PER_MINUTE: z.coerce.number().int().min(10).max(10_000).default(300),
  WEB_DIR: z.string().optional(), // a folder of static files (the admin dashboard) served at /, when set
  ADMIN_BOOTSTRAP_PASSWORD: z.string().min(10).max(200).optional(), // used once: makes the first administrator, then delete it
  DEMO_PASSWORD: z.string().min(8).max(200).optional(), // the shared password of the demo accounts (only to add them)
});

function loadConfig(env) {
  const parsed = schema.safeParse(env);
  if (!parsed.success) {
    const names = parsed.error.issues.map((i) => i.path.join('.')).join(', ');
    throw new Error(`invalid configuration: ${names}`); // names only, never values
  }
  const e = parsed.data;
  return {
    port: e.PORT,
    databaseUrl: e.DATABASE_URL,
    secret: e.APP_SECRET,
    corsOrigins: e.CORS_ORIGINS.split(',').map((s) => s.trim()).filter(Boolean),
    rateLimitPerMinute: e.RATE_LIMIT_PER_MINUTE,
    adminBootstrapPassword: e.ADMIN_BOOTSTRAP_PASSWORD || null,
    demoPassword: e.DEMO_PASSWORD || null,
    webDir: e.WEB_DIR || null,
  };
}

module.exports = { loadConfig };
