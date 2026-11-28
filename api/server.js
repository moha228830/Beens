'use strict';
// Wiring only: read the config (fails fast), open the pool, make the first administrator if needed, build the app, listen.
const { loadConfig } = require('./src/config');
const { createPool } = require('./src/db');
const { createApp } = require('./src/app');
const { ensureFirstAdmin } = require('./src/services/admin');

const config = loadConfig(process.env);
const db = createPool(config);
const app = createApp({ config, db });

ensureFirstAdmin({ db, password: config.adminBootstrapPassword })
  .then((made) => console.log(JSON.stringify({
    msg: made ? 'first administrator created' : 'first administrator not needed',
    bootstrapSecretSet: Boolean(config.adminBootstrapPassword),
  })))
  .catch(() => console.error(JSON.stringify({ msg: 'first administrator not created' })));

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
