import { readFile } from 'node:fs/promises';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

import { pool } from './db.js';

const root = dirname(fileURLToPath(import.meta.url));
const migrationPath = join(root, 'migrations', '001_initial.sql');

const sql = await readFile(migrationPath, 'utf8');
await pool.query(sql);
await pool.end();

console.log('CoParenting MX API migrations applied.');
