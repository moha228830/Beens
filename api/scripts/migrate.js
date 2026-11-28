'use strict';
// Applies db/migrations/*.sql in name order, each once, each in its own transaction. Safe to run on every start.
// Usage: DATABASE_URL=postgres://... node scripts/migrate.js
const fs = require('node:fs');
const path = require('node:path');
const { Pool } = require('pg');

const DIR = process.env.MIGRATIONS_DIR || path.join(__dirname, '..', '..', 'db', 'migrations');

async function migrate(databaseUrl, log = console.log) {
  const pool = new Pool({ connectionString: databaseUrl, max: 1 });
  try {
    await pool.query('CREATE TABLE IF NOT EXISTS schema_migrations (name text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())');
    const done = new Set((await pool.query('SELECT name FROM schema_migrations')).rows.map((r) => r.name));
    const files = fs.readdirSync(DIR).filter((f) => f.endsWith('.sql')).sort();
    for (const file of files) {
      if (done.has(file)) continue;
      const client = await pool.connect();
      try {
        await client.query('BEGIN');
        await client.query(fs.readFileSync(path.join(DIR, file), 'utf8'));
        await client.query('INSERT INTO schema_migrations (name) VALUES ($1)', [file]);
        await client.query('COMMIT');
        log(JSON.stringify({ msg: 'migration applied', file }));
      } catch (e) {
        await client.query('ROLLBACK');
        throw new Error(`migration ${file} failed: ${e.message}`);
      } finally {
        client.release();
      }
    }
  } finally {
    await pool.end();
  }
}

if (require.main === module) {
  if (!process.env.DATABASE_URL) {
    console.error('DATABASE_URL is required');
    process.exit(1);
  }
  migrate(process.env.DATABASE_URL).then(() => console.log(JSON.stringify({ msg: 'database is up to date' })), (e) => {
    console.error(e.message);
    process.exit(1);
  });
}

module.exports = { migrate };
