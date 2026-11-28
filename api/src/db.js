'use strict';
const { Pool } = require('pg');

// The only place a connection is made. All SQL in this project is parameterised ($1, $2 ...): a value is never put into the
// text of a query. A statement that runs longer than five seconds is cancelled by the database.
function createPool(config) {
  return new Pool({
    connectionString: config.databaseUrl,
    max: 10,
    idleTimeoutMillis: 30_000,
    connectionTimeoutMillis: 5_000,
    statement_timeout: 5_000,
  });
}

module.exports = { createPool };
