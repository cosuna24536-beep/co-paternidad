import { readdir, readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { pool, withTransaction } from './db.js';

const root = dirname(fileURLToPath(import.meta.url));
const migrationsDir = join(root, 'migrations');

// Asegurar tabla de control de migraciones
await pool.query(`
  create table if not exists _schema_migrations (
    version text primary key,
    applied_at timestamptz not null default now()
  );
`);

// Obtener migraciones ya aplicadas
const appliedResult = await pool.query<{ version: string }>(
  'select version from _schema_migrations order by version asc'
);
const appliedSet = new Set(appliedResult.rows.map((r) => r.version));

const files = await readdir(migrationsDir);
const sqlFiles = files.filter((f) => f.endsWith('.sql')).sort();

let newlyAppliedCount = 0;

for (const file of sqlFiles) {
  if (appliedSet.has(file)) {
    console.log(`[skip] Already applied: ${file}`);
    continue;
  }

  const sql = await readFile(join(migrationsDir, file), 'utf8');

  await withTransaction(async (client) => {
    await client.query(sql);
    await client.query(
      'insert into _schema_migrations (version) values ($1)',
      [file]
    );
  });

  console.log(`[applied] Migration: ${file}`);
  newlyAppliedCount++;
}

await pool.end();

if (newlyAppliedCount > 0) {
  console.log(`Successfully applied ${newlyAppliedCount} new migration(s).`);
} else {
  console.log('Database schema is already up to date. No new migrations.');
}
