import { beforeAll, describe, expect, it, vi } from 'vitest';
import type { FastifyInstance } from 'fastify';

process.env.NODE_ENV = 'test';
process.env.DATABASE_URL =
  process.env.DATABASE_URL || 'postgresql://test:test@127.0.0.1:5433/test';
process.env.JWT_SECRET =
  process.env.JWT_SECRET || 'test-secret-for-password-reset-suite-0123456789';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER =
  process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer test-webhook-secret';
delete process.env.SMTP_HOST;
delete process.env.SMTP_USER;
delete process.env.SMTP_PASS;

const {
  buildPasswordResetEmail,
  generateResetToken,
  hashResetToken,
  isResetTokenUsable,
  resetTokenExpiry
} = await import('../src/passwordReset.js');

const USER_ID = '22222222-2222-4222-8222-222222222222';
const TOKEN_ID = '77777777-7777-4777-8777-777777777777';

describe('passwordReset (lógica pura)', () => {
  it('genera tokens únicos y guarda solo el hash SHA-256', () => {
    const a = generateResetToken();
    const b = generateResetToken();
    expect(a).not.toBe(b);
    expect(a.length).toBeGreaterThanOrEqual(40);
    expect(hashResetToken(a)).toMatch(/^[0-9a-f]{64}$/);
    expect(hashResetToken(a)).not.toContain(a);
  });

  it('expiración corta y token vencido no usable', () => {
    const now = new Date('2026-12-20T12:00:00Z');
    const expires = resetTokenExpiry(now, 30);
    expect(expires.getTime() - now.getTime()).toBe(30 * 60_000);
    expect(isResetTokenUsable({ expires_at: expires, used_at: null }, now)).toBe(true);
    expect(
      isResetTokenUsable(
        { expires_at: expires, used_at: null },
        new Date(now.getTime() + 31 * 60_000)
      )
    ).toBe(false);
  });

  it('token ya usado no es usable (un solo uso)', () => {
    const now = new Date();
    expect(
      isResetTokenUsable(
        { expires_at: new Date(now.getTime() + 60_000), used_at: now },
        now
      )
    ).toBe(false);
    expect(isResetTokenUsable(null, now)).toBe(false);
    expect(isResetTokenUsable(undefined, now)).toBe(false);
  });

  it('correo en español con enlace y vencimiento', () => {
    const email = buildPasswordResetEmail({
      displayName: 'Ana',
      resetUrl: 'https://example.test/reset?token=abc',
      ttlMinutes: 30
    });
    expect(email.subject).toContain('CoParenting MX');
    expect(email.text).toContain('https://example.test/reset?token=abc');
    expect(email.text).toContain('30 minutos');
    expect(email.html).toContain('Crear contraseña nueva');
  });
});

describe('POST /auth/password-reset (anti-enumeración y confirmación)', () => {
  let app: FastifyInstance;
  let queries: Array<{ params: unknown[]; text: string }> = [];
  let tokenRow: {
    expires_at: Date;
    id: string;
    used_at: Date | null;
    user_id: string;
  } | null = null;
  let userExists = true;

  beforeAll(async () => {
    const server = await import('../src/server.js');
    const db = await import('../src/db.js');
    app = server.app;

    const handleQuery = async (q: unknown, paramsArg?: unknown[]) => {
      const text = (typeof q === 'string' ? q : (q as { text: string }).text)
        .replace(/\s+/g, ' ')
        .trim();
      const params = typeof q === 'string' ? (paramsArg ?? []) : [];
      queries.push({ params, text });
      const rows = (value: unknown[]) => ({ rowCount: value.length, rows: value });

      if (text === 'begin' || text === 'commit' || text === 'rollback') return rows([]);
      if (text.includes('set_config')) return rows([{}]);
      if (text.includes('select id, display_name from users')) {
        return rows(userExists ? [{ display_name: 'Ana', id: USER_ID }] : []);
      }
      if (text.includes('count(*)') && text.includes('password_reset_tokens')) {
        return rows([{ total: '0' }]);
      }
      if (text.includes('from password_reset_tokens') && text.includes('for update')) {
        return rows(tokenRow ? [tokenRow] : []);
      }
      return rows([]);
    };

    vi.spyOn(db.pool, 'query').mockImplementation(handleQuery as never);
    vi.spyOn(db.pool, 'connect').mockImplementation(
      async () =>
        ({
          query: handleQuery,
          release: () => {}
        }) as never
    );
    await app.ready();
  });

  const requestReset = (email: string) =>
    app.inject({
      method: 'POST',
      payload: { email },
      url: '/auth/password-reset'
    });

  it('respuesta idéntica exista o no el correo, y guarda hash no el token', async () => {
    userExists = true;
    queries = [];
    const existing = await requestReset('ana@example.test');
    const insert = queries.find((q) => q.text.includes('insert into password_reset_tokens'));
    expect(existing.statusCode).toBe(200);
    expect(insert).toBeTruthy();
    expect(String(insert?.params[1])).toMatch(/^[0-9a-f]{64}$/);

    userExists = false;
    queries = [];
    const missing = await requestReset('nadie@example.test');
    expect(missing.statusCode).toBe(200);
    expect(missing.json()).toEqual(existing.json());
    expect(
      queries.some((q) => q.text.includes('insert into password_reset_tokens'))
    ).toBe(false);
  });

  it('token inválido devuelve 400 genérico', async () => {
    tokenRow = null;
    const response = await app.inject({
      method: 'POST',
      payload: { newPassword: 'clave-nueva-1', token: generateResetToken() },
      url: '/auth/password-reset/confirm'
    });
    expect(response.statusCode).toBe(400);
    expect(response.json()).toEqual({ error: 'invalid_or_expired_token' });
  });

  it('token vencido devuelve 400 y no cambia la contraseña', async () => {
    tokenRow = {
      expires_at: new Date(Date.now() - 60_000),
      id: TOKEN_ID,
      used_at: null,
      user_id: USER_ID
    };
    queries = [];
    const response = await app.inject({
      method: 'POST',
      payload: { newPassword: 'clave-nueva-1', token: generateResetToken() },
      url: '/auth/password-reset/confirm'
    });
    expect(response.statusCode).toBe(400);
    expect(queries.some((q) => q.text.includes('update users'))).toBe(false);
  });

  it('token válido cambia la contraseña una vez e invalida sesiones (auth_version)', async () => {
    tokenRow = {
      expires_at: new Date(Date.now() + 10 * 60_000),
      id: TOKEN_ID,
      used_at: null,
      user_id: USER_ID
    };
    queries = [];
    const response = await app.inject({
      method: 'POST',
      payload: { newPassword: 'clave-nueva-1', token: generateResetToken() },
      url: '/auth/password-reset/confirm'
    });
    expect(response.statusCode).toBe(200);
    const update = queries.find((q) => q.text.includes('update users'));
    expect(update?.text).toContain('auth_version = auth_version + 1');
    expect(String(update?.params[0])).not.toContain('clave-nueva-1');
    expect(
      queries.some(
        (q) =>
          q.text.includes('update password_reset_tokens set used_at') &&
          q.params[0] === TOKEN_ID
      )
    ).toBe(true);

    // Reuso: el mismo token ya marcado usado se rechaza.
    tokenRow = { ...tokenRow, used_at: new Date() };
    const reuse = await app.inject({
      method: 'POST',
      payload: { newPassword: 'otra-clave-2', token: generateResetToken() },
      url: '/auth/password-reset/confirm'
    });
    expect(reuse.statusCode).toBe(400);
  });

  it('la página de confirmación se sirve en HTML', async () => {
    const response = await app.inject({
      method: 'GET',
      url: `/auth/password-reset/confirm?token=${generateResetToken()}`
    });
    expect(response.statusCode).toBe(200);
    expect(response.headers['content-type']).toContain('text/html');
    expect(response.body).toContain('Crea una contraseña nueva');
  });
});
