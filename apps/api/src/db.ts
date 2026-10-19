import pg from 'pg';

import { env } from './config.js';

export const pool = new pg.Pool({
  connectionString: env.DATABASE_URL,
  max: 12,
  // nosemgrep: problem-based-packs.insecure-transport.js-node.bypass-tls-verification.bypass-tls-verification, semgrep.coparenting-SSL-reject-unauthorized-false
  ssl: env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false
});

export async function withTransaction<T>(
  callback: (client: pg.PoolClient) => Promise<T>
) {
  const client = await pool.connect();

  try {
    await client.query('begin');
    const result = await callback(client);
    await client.query('commit');
    return result;
  } catch (error) {
    await client.query('rollback');
    throw error;
  } finally {
    client.release();
  }
}
