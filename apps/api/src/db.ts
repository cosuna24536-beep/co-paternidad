import { AsyncLocalStorage } from 'node:async_hooks';

import pg from 'pg';

import { env } from './config.js';

const rawPool = new pg.Pool({
  connectionString: env.DATABASE_URL,
  max: 12,
  // nosemgrep: problem-based-packs.insecure-transport.js-node.bypass-tls-verification.bypass-tls-verification, semgrep.coparenting-SSL-reject-unauthorized-false
  ssl: env.DB_SSL === 'true' ? { rejectUnauthorized: false } : false
});

// Contexto de seguridad por solicitud para Row Level Security (migración 029).
// requireAuth fija el usuario autenticado; los flujos sin sesión (login,
// registro, webhook de RevenueCat, avisos programados) corren como "system"
// solo sobre consultas fijas del código. Sin contexto (health, migraciones)
// la consulta va directa y las políticas RLS niegan el acceso a datos.
export type DbContext = {
  system?: boolean;
  userId?: string;
};

const dbContext = new AsyncLocalStorage<DbContext>();

export function setDbUserContext(userId: string) {
  dbContext.enterWith({ userId });
}

export function enterSystemContext() {
  dbContext.enterWith({ system: true });
}

export function runAsSystem<T>(callback: () => Promise<T>): Promise<T> {
  return dbContext.run({ system: true }, callback);
}

async function applyContext(client: pg.PoolClient, context: DbContext) {
  await client.query(
    "select set_config('app.user_id', $1, true), set_config('app.system', $2, true)",
    [context.userId ?? '', context.system ? '1' : '']
  );
}

async function query<T extends pg.QueryResultRow = pg.QueryResultRow>(
  text: string,
  params?: unknown[]
): Promise<pg.QueryResult<T>> {
  const context = dbContext.getStore();

  if (!context || (!context.userId && !context.system)) {
    return rawPool.query<T>(text, params as never[]);
  }

  const client = await pool.connect();

  try {
    await client.query('begin');
    await applyContext(client, context);
    const result = await client.query<T>(text, params as never[]);
    await client.query('commit');
    return result;
  } catch (error) {
    await client.query('rollback').catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

// Objeto con la misma superficie que usaba pg.Pool (query/connect/end) para
// que el resto del código y los tests que espían pool.query/connect sigan
// funcionando igual.
export const pool = {
  query,
  connect: () => rawPool.connect(),
  end: () => rawPool.end()
};

export async function withTransaction<T>(
  callback: (client: pg.PoolClient) => Promise<T>
) {
  const client = await pool.connect();
  const context = dbContext.getStore();

  try {
    await client.query('begin');
    if (context && (context.userId || context.system)) {
      await applyContext(client, context);
    }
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
