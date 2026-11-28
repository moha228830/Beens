'use strict';
// Wiring only: read the config (fails fast), open the pool, make the first administrator if needed, build the app, listen.
const { loadConfig } = require('./src/config');
const { createPool } = require('./src/db');
const { createApp } = require('./src/app');
const { ensureFirstAdmin } = require('./src/services/admin');
const path = require('node:path');
const fs = require('node:fs');
const { migrate } = require('./scripts/migrate');

const config = loadConfig(process.env);
// Outside Tapnova nothing else serves the dashboard, so the API serves ../web when it is there (WEB_DIR overrides it).
if (!config.webDir) {
  const web = path.join(__dirname, '..', 'web');
  if (fs.existsSync(path.join(web, 'index.html'))) config.webDir = web;
}
const db = createPool(config);
const app = createApp({ config, db });

// RUN_MIGRATIONS=true creates and updates the tables before anything else; a failed migration stops the process.
async function startUp() {
  if (process.env.RUN_MIGRATIONS === 'true') {
    try {
      await migrate(config.databaseUrl);
    } catch (e) {
      console.error(JSON.stringify({ msg: 'migrations failed', error: e.message }));
      process.exit(1);
    }
  }
  try {
    const made = await ensureFirstAdmin({ db, password: config.adminBootstrapPassword });
    console.log(JSON.stringify({ msg: made ? 'first administrator created' : 'first administrator not needed', bootstrapSecretSet: Boolean(config.adminBootstrapPassword) }));
  } catch (e) {
    console.error(JSON.stringify({ msg: 'first administrator not created', error: e.message }));
  }
}
startUp();

const server = app.listen(config.port, '0.0.0.0', () => {
  console.log(JSON.stringify({ msg: 'listening', port: config.port }));
});

function shutdown() {
  server.close(async () => {
    await db.end();
    process.exit(0);
  });
  setTimeout(() => process.exit(1), 10_000).unref();
}
process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);
