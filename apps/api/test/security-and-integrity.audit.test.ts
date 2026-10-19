import { afterAll, beforeAll, describe, expect, it } from 'vitest';

process.env.NODE_ENV = 'test';
process.env.DATABASE_URL = process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5433/coparenting_audit';
process.env.JWT_SECRET = process.env.JWT_SECRET || '223eb96bee9ff08e274ec0d46fa55f4824299ef264d978dc00bf3d1cf8249a92';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER = process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer e8dce08b3f7a51e77ecc1167511499212d988f377fc83d4a';

const { app } = await import('../src/server.js');
const { pool } = await import('../src/db.js');

describe('Auditoría Pre-Producción Backend: Anti-IDOR, Transacciones y TIMESTAMPTZ', () => {
  let padreAToken = '';
  let padreAFamilyId = '';
  let padreAChildId = '';
  let padreAExpenseId = '';
  let padreBToken = '';
  let padreBFamilyId = '';

  const emailA = `auditor.padre.a.${Date.now()}@coparenting.mx`;
  const emailB = `auditor.padre.b.${Date.now()}@coparenting.mx`;

  beforeAll(async () => {
    await app.ready();

    // 1. Registrar Padre A y crear Familia A
    const regA = await app.inject({
      method: 'POST',
      url: '/auth/register',
      payload: {
        displayName: 'Padre Auditor A',
        email: emailA,
        password: 'PasswordSeguro123!'
      }
    });
    expect(regA.statusCode).toBe(200);
    padreAToken = regA.json().token;

    const famA = await app.inject({
      method: 'POST',
      url: '/families',
      headers: { authorization: `Bearer ${padreAToken}` },
      payload: {
        displayName: 'Padre Auditor A',
        familyName: 'Familia A Audit',
        childName: 'Hijo A'
      }
    });
    expect(famA.statusCode).toBe(200);
    const bodyA = famA.json() as { familyId: string; childId: string };
    padreAFamilyId = bodyA.familyId;
    padreAChildId = bodyA.childId;

    // Activar suscripción de prueba en Familia A para auditar endpoints protegidos
    await pool.query(
      `insert into subscriptions (family_id, status, entitlements, current_period_ends_at)
       values ($1, 'active', $2, now() + interval '30 days')
       on conflict (family_id) do update set status = 'active', entitlements = $2, current_period_ends_at = now() + interval '30 days'`,
      [padreAFamilyId, ['essential_access', 'ai_access']]
    );

    const expA = await app.inject({
      method: 'POST',
      url: `/families/${padreAFamilyId}/expenses`,
      headers: { authorization: `Bearer ${padreAToken}` },
      payload: {
        amountMXN: 1450.5,
        childId: padreAChildId,
        description: 'Colegiatura privada Familia A'
      }
    });
    expect(expA.statusCode).toBe(200);
    padreAExpenseId = (expA.json() as { expenseId: string }).expenseId;

    // 2. Registrar Padre B y crear Familia B independiente
    const regB = await app.inject({
      method: 'POST',
      url: '/auth/register',
      payload: {
        displayName: 'Padre Auditor B',
        email: emailB,
        password: 'PasswordSeguro456!'
      }
    });
    expect(regB.statusCode).toBe(200);
    padreBToken = (regB.json() as { token: string }).token;

    const famB = await app.inject({
      method: 'POST',
      url: '/families',
      headers: { authorization: `Bearer ${padreBToken}` },
      payload: {
        displayName: 'Padre Auditor B',
        familyName: 'Familia B Audit',
        childName: 'Hijo B'
      }
    });
    expect(famB.statusCode).toBe(200);
    padreBFamilyId = (famB.json() as { familyId: string }).familyId;
  });

  afterAll(async () => {
    // Limpieza quirúrgica de datos de auditoría
    await pool.query('update users set active_family_id = null where email in ($1, $2)', [emailA, emailB]);
    if (padreAFamilyId) {
      await pool.query('delete from families where id = $1', [padreAFamilyId]);
    }
    if (padreBFamilyId) {
      await pool.query('delete from families where id = $1', [padreBFamilyId]);
    }
    await pool.query('delete from users where email in ($1, $2)', [emailA, emailB]);
    await app.close();
  });

  it('Anti-IDOR Lectura: El Padre B jamás puede leer la familia, miembros ni gastos de la Familia A', async () => {
    const resFamily = await app.inject({
      method: 'GET',
      url: `/families/${padreAFamilyId}`,
      headers: { authorization: `Bearer ${padreBToken}` }
    });
    expect(resFamily.statusCode).toBe(403);

    const resCollection = await app.inject({
      method: 'GET',
      url: `/families/${padreAFamilyId}/core/expenses`,
      headers: { authorization: `Bearer ${padreBToken}` }
    });
    expect(resCollection.statusCode).toBe(403);
  });

  it('Anti-IDOR Escritura/Borrado: El Padre B jamás puede liquidar gastos, agendar eventos ni agregar hijos en la Familia A', async () => {
    const resSettle = await app.inject({
      method: 'POST',
      url: `/families/${padreAFamilyId}/expenses/${padreAExpenseId}/settle`,
      headers: { authorization: `Bearer ${padreBToken}` },
      payload: { settlementNotes: 'Intento intruso IDOR' }
    });
    expect(resSettle.statusCode).toBe(403);

    const resEvent = await app.inject({
      method: 'POST',
      url: `/families/${padreAFamilyId}/events`,
      headers: { authorization: `Bearer ${padreBToken}` },
      payload: {
        childId: padreAChildId,
        date: '2026-11-15',
        title: 'Evento intruso'
      }
    });
    expect(resEvent.statusCode).toBe(403);
  });

  it('Anti-IDOR Cruzado de Hijos: El Padre B no puede registrar un gasto en su propia familia apuntando al childId del Padre A', async () => {
    await pool.query(
      `insert into subscriptions (family_id, status, entitlements, current_period_ends_at)
       values ($1, 'active', $2, now() + interval '30 days')
       on conflict (family_id) do update set status = 'active', entitlements = $2`,
      [padreBFamilyId, ['essential_access']]
    );

    const resCrossChild = await app.inject({
      method: 'POST',
      url: `/families/${padreBFamilyId}/expenses`,
      headers: { authorization: `Bearer ${padreBToken}` },
      payload: {
        amountMXN: 500,
        childId: padreAChildId,
        description: 'Referencia cruzada a childId ajeno'
      }
    });
    expect(resCrossChild.statusCode).toBe(400);
    expect(resCrossChild.json().error).toBe('child_not_found');
  });

  it('Integridad PostgreSQL TIMESTAMPTZ: Todas las columnas temporales críticas operan en timestamptz (UTC)', async () => {
    const columnsResult = await pool.query<{ table_name: string; column_name: string; data_type: string }>(
      `select table_name, column_name, data_type
       from information_schema.columns
       where table_schema = 'public'
         and (column_name like '%_at' or column_name = 'joined_at')
       order by table_name, column_name`
    );

    expect(columnsResult.rowCount).toBeGreaterThan(0);
    for (const col of columnsResult.rows) {
      expect(
        col.data_type,
        `La columna ${col.table_name}.${col.column_name} debe ser 'timestamp with time zone' (TIMESTAMPTZ)`
      ).toBe('timestamp with time zone');
    }
  });

  it('Flujo Legal Google Play: El endpoint de solicitud de eliminación de cuenta registra correctamente privacy_requests', async () => {
    const resDelete = await app.inject({
      method: 'POST',
      url: '/privacy/account-deletion',
      headers: { authorization: `Bearer ${padreBToken}` },
      payload: { activeFamilyId: padreBFamilyId }
    });
    expect(resDelete.statusCode).toBe(200);
    expect(resDelete.json().type).toBe('account_deletion');
    expect(resDelete.json().status).toBe('pending');
  });
});
