'use strict';
// Adds the demo data beside the real data (or removes it with --remove). Never changes existing rows.
// Usage: DATABASE_URL=postgres://... node scripts/seed.js [--remove]
const { Pool } = require('pg');
const { seedDemo, removeDemo, DEMO_PASSWORD } = require('../src/seed');

(async () => {
  if (!process.env.DATABASE_URL) {
    console.error('DATABASE_URL is required');
    process.exit(1);
  }
  const db = new Pool({ connectionString: process.env.DATABASE_URL, max: 1 });
  try {
    if (process.argv.includes('--remove')) {
      console.log(JSON.stringify({ msg: 'demo data removed', ...(await removeDemo(db)) }));
    } else {
      const r = await seedDemo(db);
      console.log(JSON.stringify(r.created
        ? { msg: 'demo data added', accounts: '50000001-50000014', password: DEMO_PASSWORD }
        : { msg: 'demo data is already there; nothing changed' }));
    }
  } finally {
    await db.end();
  }
})().catch((e) => {
  console.error(e.message);
  process.exit(1);
});
