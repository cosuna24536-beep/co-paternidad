import { afterAll, beforeAll, describe, expect, it } from 'vitest';

process.env.NODE_ENV = 'test';
process.env.DATABASE_URL = process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5433/coparenting_audit';
process.env.JWT_SECRET = process.env.JWT_SECRET || '223eb96bee9ff08e274ec0d46fa55f4824299ef264d978dc00bf3d1cf8249a92';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER = process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer e8dce08b3f7a51e77ecc1167511499212d988f377fc83d4a';

const { app } = await import('../src/server.js');
const { pool } = await import('../src/db.js');
const { env } = await import('../src/config.js');

// Pruebas de la estrategia de planes: Gratis con 5 gastos al mes, Esencial sin límite,
// expediente exclusivo de Plus, plan anual de Esencial y prueba gratis por RevenueCat.
describe('Monetización: límites por plan, expediente Plus y webhook de RevenueCat', () => {
  const email = `monetizacion.${Date.now()}@coparenting.mx`;
  let token = '';
  let familyId = '';
  let childId = '';

  const auth = () => ({ authorization: `Bearer ${token}` });
  const addExpense = (description: string) =>
    app.inject({
      method: 'POST',
      url: `/families/${familyId}/expenses`,
      headers: auth(),
      payload: { amountMXN: 100, childId, description }
    });
  const setSubscription = (status: string, entitlements: string[]) =>
    pool.query(
      `insert into subscriptions (family_id, status, entitlements, current_period_ends_at)
       values ($1, $2, $3, now() + interval '30 days')
       on conflict (family_id) do update
         set status = $2, entitlements = $3, current_period_ends_at = now() + interval '30 days'`,
      [familyId, status, entitlements]
    );

  beforeAll(async () => {
    await app.ready();

    const reg = await app.inject({
      method: 'POST',
      url: '/auth/register',
      payload: { displayName: 'Prueba Monetizacion', email, password: 'PasswordSeguro123!' }
    });
    expect(reg.statusCode).toBe(200);
    token = reg.json().token;

    const fam = await app.inject({
      method: 'POST',
      url: '/families',
      headers: auth(),
      payload: { displayName: 'Prueba Monetizacion', familyName: 'Familia Monetizacion', childName: 'Hijo' }
    });
    expect(fam.statusCode).toBe(200);
    familyId = fam.json().familyId;
    childId = fam.json().childId;
  });

  afterAll(async () => {
    await pool.query('update users set active_family_id = null where email = $1', [email]);
    if (familyId) {
      await pool.query('delete from families where id = $1', [familyId]);
    }
    await pool.query('delete from users where email = $1', [email]);
    await pool.end();
    await app.close();
  });

  it('usa las cuotas de IA decididas y el límite gratis por defecto', () => {
    expect(env.AI_ESSENTIAL_MONTHLY_CALLS).toBe(10);
    expect(env.AI_PLUS_MONTHLY_CALLS).toBe(40);
    expect(env.FREE_MONTHLY_EXPENSES).toBe(5);
  });

  it('Gratis registra 5 gastos al mes y el sexto exige Esencial', async () => {
    for (let i = 1; i <= env.FREE_MONTHLY_EXPENSES; i += 1) {
      const res = await addExpense(`Gasto gratis ${i}`);
      expect(res.statusCode).toBe(200);
    }

    const sixth = await addExpense('Gasto gratis 6');
    expect(sixth.statusCode).toBe(402);
    expect(sixth.body).toContain('free_expense_limit_reached');

    const family = await app.inject({ method: 'GET', url: `/families/${familyId}`, headers: auth() });
    expect(family.statusCode).toBe(200);
    expect(family.json().subscription.freeExpenseLimit).toBe(env.FREE_MONTHLY_EXPENSES);
    expect(family.json().subscription.freeExpensesUsed).toBe(env.FREE_MONTHLY_EXPENSES);
  });

  it('Gratis no puede saldar gastos ni pedir el expediente', async () => {
    const settle = await app.inject({
      method: 'POST',
      url: `/families/${familyId}/expenses/settle-all`,
      headers: auth(),
      payload: {}
    });
    expect(settle.statusCode).toBe(402);
    expect(settle.body).toContain('essential_access_required');

    const dossier = await app.inject({
      method: 'GET',
      url: `/families/${familyId}/reports/dossier`,
      headers: auth()
    });
    expect(dossier.statusCode).toBe(402);
    expect(dossier.body).toContain('plus_access_required');
  });

  it('Esencial registra gastos sin límite pero no obtiene el expediente', async () => {
    await setSubscription('active', ['essential_access']);

    const sixth = await addExpense('Gasto esencial 6');
    expect(sixth.statusCode).toBe(200);

    const dossier = await app.inject({
      method: 'GET',
      url: `/families/${familyId}/reports/dossier`,
      headers: auth()
    });
    expect(dossier.statusCode).toBe(402);
    expect(dossier.body).toContain('plus_access_required');
  });

  it('Plus obtiene el expediente con huella de integridad y queda en la bitácora', async () => {
    await setSubscription('active', ['essential_access', 'ai_access']);

    const res = await app.inject({
      method: 'GET',
      url: `/families/${familyId}/reports/dossier?includeChat=false`,
      headers: auth()
    });
    expect(res.statusCode).toBe(200);

    const body = res.json();
    expect(body.folio).toMatch(/^CP-DOS-/);
    expect(body.integrityHash).toMatch(/^[0-9a-f]{64}$/);
    expect(body.summary.expenseCount).toBe(6);
    expect(body.summary.totalExpenses).toBe(600);
    expect(body.summary.chatIncluded).toBe(false);
    expect(body.messages).toHaveLength(0);
    expect(body.legalNotice).toContain('No tiene validez oficial');

    const audit = await pool.query(
      `select count(*)::int as total from audit_entries where family_id = $1 and action = 'dossier.generated'`,
      [familyId]
    );
    expect(audit.rows[0].total).toBe(1);
  });

  it('rechaza fechas inválidas en el expediente', async () => {
    const res = await app.inject({
      method: 'GET',
      url: `/families/${familyId}/reports/dossier?from=ayer`,
      headers: auth()
    });
    expect(res.statusCode).toBe(400);
  });

  it('el webhook marca la prueba gratis como trialing y reconoce el Esencial anual', async () => {
    const res = await app.inject({
      method: 'POST',
      url: '/webhooks/revenuecat',
      headers: { authorization: process.env.REVENUECAT_WEBHOOK_AUTH_HEADER },
      payload: {
        event: {
          app_user_id: familyId,
          entitlement_ids: ['essential_access'],
          expiration_at_ms: Date.now() + 7 * 24 * 60 * 60 * 1000,
          period_type: 'TRIAL',
          product_id: 'essential_yearly:base',
          store: 'PLAY_STORE',
          type: 'INITIAL_PURCHASE'
        }
      }
    });
    expect(res.statusCode).toBe(200);

    const row = await pool.query('select status::text as status, plan_id from subscriptions where family_id = $1', [familyId]);
    expect(row.rows[0].status).toBe('trialing');
    expect(row.rows[0].plan_id).toBe('essential_yearly');

    const expense = await addExpense('Gasto durante la prueba');
    expect(expense.statusCode).toBe(200);
  });
});
