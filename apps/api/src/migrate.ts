import { readdir, readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { pool } from './db.js';

const root = dirname(fileURLToPath(import.meta.url));
const migrationsDir = join(root, 'migrations');

const files = await readdir(migrationsDir);
const sqlFiles = files.filter(f => f.endsWith('.sql')).sort();

for (const file of sqlFiles) {
  const sql = await readFile(join(migrationsDir, file), 'utf8');
  await pool.query(sql);
  console.log(`Applied migration: ${file}`);
}

await pool.end();

console.log('All CoParenting MX API migrations applied successfully.');
