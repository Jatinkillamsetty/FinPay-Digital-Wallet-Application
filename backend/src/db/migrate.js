'use strict';

const fs = require('fs');
const path = require('path');
const { pool, withTransaction } = require('./pool');

const MIGRATIONS_DIR = path.join(__dirname, 'migrations');

async function runMigrations() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      filename TEXT PRIMARY KEY,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    )
  `);

  const files = fs
    .readdirSync(MIGRATIONS_DIR)
    .filter((file) => file.endsWith('.sql'))
    .sort();

  const { rows: appliedRows } = await pool.query(
    'SELECT filename FROM schema_migrations'
  );
  const applied = new Set(appliedRows.map((row) => row.filename));

  for (const filename of files) {
    if (applied.has(filename)) {
      console.log(`[migrate] Skipping already applied: ${filename}`);
      continue;
    }

    const sql = fs.readFileSync(path.join(MIGRATIONS_DIR, filename), 'utf8');
    await withTransaction(async (client) => {
      await client.query(sql);
      await client.query(
        'INSERT INTO schema_migrations (filename) VALUES ($1)',
        [filename]
      );
    });
    console.log(`[migrate] Applied: ${filename}`);
  }
}

if (require.main === module) {
  runMigrations()
    .then(() => {
      console.log('[migrate] All migrations applied successfully.');
      return pool.end();
    })
    .catch((err) => {
      console.error('[migrate] Migration failed:', err);
      process.exit(1);
    });
}

module.exports = { runMigrations };
