import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import jwt from 'jsonwebtoken';
import type { FastifyInstance } from 'fastify';

process.env.NODE_ENV = 'test';
process.env.DATABASE_URL = process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5433/coparenting_audit';
process.env.JWT_SECRET = process.env.JWT_SECRET || '223eb96bee9ff08e274ec0d46fa55f4824299ef264d978dc00bf3d1cf8249a92';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER = process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer test-secret';

const FAMILY = '11111111-1111-4111-8111-111111111111';
const OWNER = '22222222-2222-4222-8222-222222222222';
const OTHER = '33333333-3333-4333-8333-333333333333';
const EXPENSE = '44444444-4444-4444-8444-444444444444';
const CHILD = '55555555-5555-4555-8555-555555555555';

let app: FastifyInstance;
let queries: string[] = [];

// Pool simulado: un gasto privado que pertenece a OWNER.
describe('Gasto privado: sin saldo, sin aviso y sin acceso del otro padre/madre', () => {
  beforeAll(async () => {
    app = (await import('../src/server.js')).app;
    const { pool } = await import('../src/db.js');
    vi.spyOn(pool, 'query').mockImplementation(async (q: any) => {
      const text: string = typeof q === 'string' ? q : q.text;
      queries.push(text.replace(/\s+/g, ' '));
      const rows = (r: unknown[]) => ({ rows: r, rowCount: r.length }) as any;
      if (text.includes('select auth_version from users')) return rows([{ auth_version: 0 }]);
      if (text.includes('from family_members') && text.includes('select role')) return rows([{ role: 'coParent' }]);
      if (text.includes('from subscriptions')) {
        return rows([{ status: 'active', entitlements: ['essential_access', 'ai_access'], current_period_ends_at: new Date(Date.now() + 864e5) }]);
      }
      if (text.includes('from children')) return rows([{ id: CHILD }]);
      if (text.includes('insert into expenses')) return rows([{ id: EXPENSE }]);
      if (/select[^;]*is_private[^;]*from expenses where id = \$1/s.test(text)) {
        return rows([{ id: EXPENSE, paid_by_user_id: OWNER, description: 'x', amount_mxn: '1', status: 'pending', is_private: true }]);
      }
      return rows([]);
    });
    await app.ready();
  });

  beforeEach(() => { queries = []; });

  const auth = (id: string) => ({
    authorization: `Bearer ${jwt.sign({ id, email: 'a@b.test', displayName: 'A' }, process.env.JWT_SECRET!, {
      audience: 'coparentingmx-mobile', issuer: 'coparentingmx-api', algorithm: 'HS256'
    })}`
  });
  const post = (url: string, userId: string, payload: object = {}) =>
    app.inject({ method: 'POST', url: `/families/${FAMILY}${url}`, headers: auth(userId), payload });
  const get = (url: string) => app.inject({ method: 'GET', url: `/families/${FAMILY}${url}`, headers: auth(OTHER) });
  const sql = (needle: string) => queries.filter((q) => q.includes(needle));
  const settle = () => new Promise((r) => setTimeout(r, 20));

  const create = (isPrivate: boolean) =>
    post('/expenses', OWNER, { childId: CHILD, description: 'Prueba', amountMXN: 1, splitPctA: 50, isPrivate });

  it('crear privado no busca al otro padre para notificarlo', async () => {
    expect((await create(true)).statusCode).toBe(200);
    await settle();
    expect(sql('fcm_token')).toHaveLength(0);
  });

  it('control: crear compartido si busca al otro padre', async () => {
    expect((await create(false)).statusCode).toBe(200);
    await settle();
    expect(sql('fcm_token').length).toBeGreaterThan(0);
  });

  it('el saldo excluye privados', async () => {
    await get('/core/expenses/balance');
    expect(sql('owed_to_me')[0]).toContain('is_private = false');
  });

  it('el otro padre no puede liquidar ni revisar un gasto privado', async () => {
    expect((await post(`/expenses/${EXPENSE}/settle`, OTHER)).statusCode).toBe(404);
    expect((await post(`/expenses/${EXPENSE}/review`, OTHER, { decision: 'approve' })).statusCode).toBe(404);
    expect(sql('update expenses')).toHaveLength(0);
  });

  it('el dueno tampoco puede liquidar su propio gasto privado', async () => {
    expect((await post(`/expenses/${EXPENSE}/settle`, OWNER)).statusCode).toBe(400);
    expect(sql('update expenses')).toHaveLength(0);
  });

  it('liquidar todo y pedir comprobante no tocan privados', async () => {
    await post('/expenses/settle-all', OTHER);
    expect(sql('update expenses')[0]).toContain('is_private = false');
    queries = [];
    await post(`/expenses/${EXPENSE}/request-receipt`, OTHER);
    expect(sql('update expenses')[0]).toContain('is_private = false');
  });

  it('adjuntar comprobante exige ser dueno si es privado', async () => {
    await post(`/expenses/${EXPENSE}/evidence`, OTHER, { evidenceFileId: CHILD });
    const guard = sql('from family_files').concat(sql('update expenses'));
    expect(sql('update expenses').every((q) => q.includes('is_private = false or paid_by_user_id'))).toBe(true);
    expect(guard.length).toBeGreaterThan(0);
  });

  it.each(['/reports/expenses', '/reports/dossier?from=2026-01-01&to=2026-12-31'])('%s excluye privados', async (url) => {
    await get(url);
    const q = sql('from expenses e');
    expect(q.length).toBeGreaterThan(0);
    expect(q[0]).toContain('e.is_private = false');
  });

  it.each(['/files', `/files/${CHILD}/download`, '/activity'])('%s oculta lo ligado a un gasto privado ajeno', async (url) => {
    await get(url);
    expect(queries.some((q) => q.includes('x.is_private and x.paid_by_user_id <>'))).toBe(true);
  });
});
