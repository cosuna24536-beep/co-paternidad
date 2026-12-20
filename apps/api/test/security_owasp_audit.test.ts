import { describe, expect, it, vi, beforeAll } from 'vitest';
import jwt from 'jsonwebtoken';
import type { FastifyInstance } from 'fastify';
import type pg from 'pg';

process.env.NODE_ENV = 'test';
process.env.DATABASE_URL = process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5433/coparenting_audit';
process.env.JWT_SECRET = process.env.JWT_SECRET || '223eb96bee9ff08e274ec0d46fa55f4824299ef264d978dc00bf3d1cf8249a92';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER = process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer test-secret';

let app: FastifyInstance;
let pool: pg.Pool;

describe('OWASP API Security Top 10 - Auditoría Defensiva Automatizada', () => {
  beforeAll(async () => {
    const serverMod = await import('../src/server.js');
    const dbMod = await import('../src/db.js');
    app = serverMod.app;
    pool = dbMod.pool;

    // Mockear pool.query para pruebas aisladas sin requerir BD activa
    vi.spyOn(pool, 'query').mockImplementation(async (queryText: any) => {
      const text = typeof queryText === 'string' ? queryText : queryText.text || '';
      if (text.includes('select auth_version from users')) return { rows: [{ auth_version: 0 }], rowCount: 1 } as any;
      if (text.includes('select 1')) {
        return { rows: [{ '?column?': 1 }], rowCount: 1 } as any;
      }
      // Simular que el usuario no pertenece a la familia ajena
      if (text.includes('family_members')) {
        return { rows: [], rowCount: 0 } as any;
      }
      return { rows: [], rowCount: 0 } as any;
    });

    await app.ready();
  });

  it('1. Cabeceras HTTP Defensivas (Helmet & CSP): Deben mitigar Sniffing, Clickjacking y Cross-Origin', async () => {
    const res = await app.inject({
      method: 'GET',
      url: '/health'
    });

    expect(res.statusCode).toBe(200);
    // X-Content-Type-Options: nosniff
    expect(res.headers['x-content-type-options']).toBe('nosniff');
    // X-Frame-Options: SAMEORIGIN o DENY
    expect(res.headers['x-frame-options']).toBe('SAMEORIGIN');
    // Content-Security-Policy configurada
    expect(res.headers['content-security-policy']).toBeDefined();
    // Cross-Origin-Resource-Policy
    expect(res.headers['cross-origin-resource-policy']).toBe('cross-origin');
    // Referrer-Policy
    expect(res.headers['referrer-policy']).toBe('strict-origin-when-cross-origin');
  });

  it('2. Broken Authentication / JWT: Debe rechazar tokens forjados con alg="none"', async () => {
    const forgedPayload = {
      id: 'attacker-uuid',
      email: 'attacker@evil.com',
      displayName: 'Hacker',
      aud: 'coparentingmx-mobile',
      iss: 'coparentingmx-api'
    };
    const headerB64 = Buffer.from(JSON.stringify({ alg: 'none', typ: 'JWT' })).toString('base64url');
    const payloadB64 = Buffer.from(JSON.stringify(forgedPayload)).toString('base64url');
    const noneToken = `${headerB64}.${payloadB64}.`;

    const res = await app.inject({
      method: 'GET',
      url: '/families/fam-test-123',
      headers: {
        authorization: `Bearer ${noneToken}`
      }
    });

    expect(res.statusCode).toBe(401);
    expect(res.json().error).toBe('invalid_token');
  });

  it('3. Broken Authentication / JWT: Debe rechazar tokens firmados con clave secreta arbitraria', async () => {
    const fakeToken = jwt.sign(
      { id: 'fake-user-id', email: 'fake@coparenting.mx', displayName: 'Fake User' },
      'wrong-secret-key-12345678901234567890',
      {
        algorithm: 'HS256',
        audience: 'coparentingmx-mobile',
        issuer: 'coparentingmx-api'
      }
    );

    const res = await app.inject({
      method: 'GET',
      url: '/families/fam-test-123',
      headers: {
        authorization: `Bearer ${fakeToken}`
      }
    });

    expect(res.statusCode).toBe(401);
    expect(res.json().error).toBe('invalid_token');
  });

  it('4. Broken Object Level Authorization (BOLA/IDOR): Petición sin token a rutas familiares debe arrojar 401', async () => {
    const res = await app.inject({
      method: 'GET',
      url: '/families/any-family-uuid'
    });

    expect(res.statusCode).toBe(401);
    expect(res.json().error).toBe('auth_required');
  });

  it('5. Broken Object Level Authorization (BOLA/IDOR): Usuario autenticado accediendo a familia ajena debe arrojar 403', async () => {
    const validUserToken = jwt.sign(
      { id: 'a0000000-0000-4000-8000-000000000001', email: 'legit@coparenting.mx', displayName: 'Legit User' },
      process.env.JWT_SECRET!,
      {
        algorithm: 'HS256',
        audience: 'coparentingmx-mobile',
        issuer: 'coparentingmx-api',
        expiresIn: '1h'
      }
    );

    const res = await app.inject({
      method: 'GET',
      url: '/families/b0000000-0000-4000-8000-000000000002',
      headers: {
        authorization: `Bearer ${validUserToken}`
      }
    });

    expect(res.statusCode).toBe(403);
    expect(res.json().error).toBe('family_access_required');
  });

  it('6. Rate Limiting Anti-Fuerza-Bruta en /auth/login: Debe arrojar 429 tras ráfagas excesivas', async () => {
    let triggeredRateLimit = false;

    // Disparamos 15 peticiones consecutivas desde la misma IP simulada
    for (let i = 0; i < 15; i++) {
      const res = await app.inject({
        method: 'POST',
        url: '/auth/login',
        headers: {
          'x-forwarded-for': '198.51.100.42'
        },
        payload: {
          email: 'nonexistent@test.com',
          password: 'wrongpassword'
        }
      });

      if (res.statusCode === 429) {
        triggeredRateLimit = true;
        const body = res.json();
        expect(body.error).toMatch(/rate limit/i);
        break;
      }
    }

    expect(triggeredRateLimit).toBe(true);
  });

  it('7. Resiliencia de Serialización: birthDate en formato string de PostgreSQL y entitlements parseados correctamente', async () => {
    // Mockear pertenencia activa y retorno de hijos/suscripción con tipos mixtos (string y Date)
    vi.spyOn(pool, 'query').mockImplementation(async (queryText: any) => {
      const text = typeof queryText === 'string' ? queryText : queryText.text || '';
      if (text.includes('select auth_version from users')) return { rows: [{ auth_version: 0 }], rowCount: 1 } as any;
      if (text.includes('family_members')) {
        return { rows: [{ role: 'payer' }], rowCount: 1 } as any;
      }
      if (text.includes('from children')) {
        return {
          rows: [
            { id: 'c1', display_name: 'Mateo', birth_date: '2018-05-12', avatar_label: 'M', is_active: true },
            { id: 'c2', display_name: 'Sofia', birth_date: new Date('2020-10-01T00:00:00Z'), avatar_label: 'S', is_active: true }
          ],
          rowCount: 2
        } as any;
      }
      if (text.includes('from subscriptions')) {
        return {
          rows: [
            {
              family_id: 'b0000000-0000-4000-8000-000000000002',
              status: 'active',
              current_period_ends_at: '2027-01-01T00:00:00.000Z',
              entitlements: '{essential_access,ai_access}'
            }
          ],
          rowCount: 1
        } as any;
      }
      return { rows: [], rowCount: 0 } as any;
    });

    const validUserToken = jwt.sign(
      { id: 'a0000000-0000-4000-8000-000000000001', email: 'legit@coparenting.mx', displayName: 'Legit User' },
      process.env.JWT_SECRET!,
      {
        algorithm: 'HS256',
        audience: 'coparentingmx-mobile',
        issuer: 'coparentingmx-api',
        expiresIn: '1h'
      }
    );

    const res = await app.inject({
      method: 'GET',
      url: '/families/b0000000-0000-4000-8000-000000000002',
      headers: {
        authorization: `Bearer ${validUserToken}`
      }
    });

    expect(res.statusCode).toBe(200);
    const body = res.json();
    // Mateo con birth_date string de PG debe mapearse a '2018-05-12' (no null)
    expect(body.children[0].birthDate).toBe('2018-05-12');
    // Sofia con birth_date Date object debe mapearse a '2020-10-01'
    expect(body.children[1].birthDate).toBe('2020-10-01');
    // entitlements en formato PG array string '{...}' debe parsearse a array
    expect(body.subscription.entitlements).toEqual(['essential_access', 'ai_access']);
    expect(body.subscription.currentPeriodEndsAt).toBe('2027-01-01T00:00:00.000Z');
  });
});
