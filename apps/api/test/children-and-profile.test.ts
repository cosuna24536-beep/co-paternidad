import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import jwt from 'jsonwebtoken';
import type { FastifyInstance } from 'fastify';

process.env.NODE_ENV = 'test';
process.env.DATABASE_URL = process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5433/coparenting_audit';
process.env.JWT_SECRET = process.env.JWT_SECRET || '223eb96bee9ff08e274ec0d46fa55f4824299ef264d978dc00bf3d1cf8249a92';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER = process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer test-secret';

const FAMILY = '11111111-1111-4111-8111-111111111111';
const USER_ID = '22222222-2222-4222-8222-222222222222';
const OTHER_USER = '33333333-3333-4333-8333-333333333333';
const CHILD_ID = '55555555-5555-4555-8555-555555555555';
const MISSING_CHILD = '66666666-6666-4666-8666-666666666666';

let app: FastifyInstance;
let queries: Array<{ text: string; params: unknown[] }> = [];
let mockRole: 'payer' | 'coParent' | 'viewer' = 'payer';
let mockChildRow: {
  id: string;
  display_name: string;
  birth_date: string | null;
  avatar_label: string;
  is_active: boolean;
} | null = {
  id: CHILD_ID,
  display_name: 'Prueba',
  birth_date: '2020-05-10',
  avatar_label: 'P',
  is_active: true
};
let mockUserRow = {
  id: USER_ID,
  email: 'cesar@ejemplo.mx',
  display_name: 'Nombre Actualizado BD',
  active_family_id: FAMILY,
  photo_url: 'https://lh3.googleusercontent.com/avatar.jpg',
  avatar_id: 'adult_a' as string | null
};

describe('Fase 8: gestión de hijos (PATCH/DELETE) y perfil (GET/PATCH /me, avatares)', () => {
  beforeAll(async () => {
    app = (await import('../src/server.js')).app;
    const { pool } = await import('../src/db.js');

    const handleQuery = async (q: any, paramsArg?: unknown[]) => {
      const text: string = (typeof q === 'string' ? q : q.text).replace(/\s+/g, ' ').trim();
      const params: unknown[] = typeof q === 'string' ? (paramsArg ?? []) : (q.values ?? []);
      queries.push({ text, params });
      const rows = (r: unknown[]) => ({ rows: r, rowCount: r.length }) as any;
      if (text.includes('select auth_version from users')) return rows([{ auth_version: 0 }]);

      if (text === 'begin' || text === 'commit' || text === 'rollback') {
        return rows([]);
      }
      if (text.includes('select role from family_members')) {
        return rows([{ role: mockRole }]);
      }
      if (text.includes('from children where id = $1 and family_id = $2 and is_active = true')) {
        if (params[0] === CHILD_ID && mockChildRow) {
          return rows([mockChildRow]);
        }
        return rows([]);
      }
      if (text.startsWith('update children set display_name = $1, birth_date = $2')) {
        const [display_name, birth_date, avatar_label] = params as [string, string | null, string];
        mockChildRow = {
          id: CHILD_ID,
          display_name,
          birth_date,
          avatar_label,
          is_active: true
        };
        return rows([mockChildRow]);
      }
      if (text.startsWith('update children set is_active = false')) {
        if (mockChildRow) {
          mockChildRow = { ...mockChildRow, is_active: false };
        }
        return rows([]);
      }
      if (text.includes('from children where family_id = $1 and is_active = true')) {
        return rows(mockChildRow && mockChildRow.is_active ? [mockChildRow] : []);
      }
      if (text.includes('from family_members fm left join users u on u.id = fm.user_id')) {
        return rows([
          {
            user_id: USER_ID,
            role: 'payer',
            display_name: mockUserRow.display_name,
            invited_by_user_id: null,
            joined_at: new Date('2026-01-01T00:00:00Z'),
            is_active: true,
            photo_url: mockUserRow.photo_url,
            avatar_id: mockUserRow.avatar_id
          },
          {
            user_id: OTHER_USER,
            role: 'coParent',
            display_name: 'CoPadre',
            invited_by_user_id: USER_ID,
            joined_at: new Date('2026-01-02T00:00:00Z'),
            is_active: true,
            photo_url: null,
            avatar_id: 'adult_neutral'
          }
        ]);
      }
      if (text.includes('from subscriptions where family_id = $1')) {
        return rows([{ status: 'active', entitlements: ['essential_access'], current_period_ends_at: new Date(Date.now() + 864e5) }]);
      }
      if (text.includes('from expenses where family_id = $1')) {
        return rows([{ total: '0' }]);
      }
      if (text.includes('from users where id = $1') && text.startsWith('select')) {
        return rows([mockUserRow]);
      }
      if (text.startsWith('update users set display_name = $1, avatar_id = $2, photo_url = $3')) {
        const [display_name, avatar_id, photo_url] = params as [string, string | null, string | null];
        mockUserRow = { ...mockUserRow, display_name, avatar_id, photo_url };
        return rows([mockUserRow]);
      }
      if (text.startsWith('update users set photo_url = null')) {
        mockUserRow = { ...mockUserRow, photo_url: null };
        return rows([mockUserRow]);
      }
      if (text.startsWith('update family_members set display_name = $1')) {
        return rows([]);
      }
      if (text.startsWith('insert into audit_entries')) {
        return rows([]);
      }
      return rows([]);
    };

    vi.spyOn(pool, 'query').mockImplementation(handleQuery as any);
    vi.spyOn(pool, 'connect').mockImplementation(async () => ({
      query: handleQuery,
      release: () => {}
    }) as any);

    await app.ready();
  });

  beforeEach(() => {
    queries = [];
    mockRole = 'payer';
    mockChildRow = {
      id: CHILD_ID,
      display_name: 'Prueba',
      birth_date: '2020-05-10',
      avatar_label: 'P',
      is_active: true
    };
    mockUserRow = {
      id: USER_ID,
      email: 'cesar@ejemplo.mx',
      display_name: 'Nombre Actualizado BD',
      active_family_id: FAMILY,
      photo_url: 'https://lh3.googleusercontent.com/avatar.jpg',
      avatar_id: 'adult_a'
    };
  });

  const auth = (displayName = 'Nombre Viejo JWT') => ({
    authorization: `Bearer ${jwt.sign(
      { id: USER_ID, email: 'cesar@ejemplo.mx', displayName },
      process.env.JWT_SECRET!,
      { audience: 'coparentingmx-mobile', issuer: 'coparentingmx-api', algorithm: 'HS256' }
    )}`
  });

  it('PATCH /children valida auth, rol, fecha, permite limpiar birthDate y registra auditoría', async () => {
    const unauth = await app.inject({
      method: 'PATCH',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      payload: { displayName: 'Nuevo' }
    });
    expect(unauth.statusCode).toBe(401);

    mockRole = 'viewer';
    const forbidden = await app.inject({
      method: 'PATCH',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      headers: auth(),
      payload: { displayName: 'Nuevo' }
    });
    expect(forbidden.statusCode).toBe(403);

    mockRole = 'payer';
    const emptyBody = await app.inject({
      method: 'PATCH',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      headers: auth(),
      payload: {}
    });
    expect(emptyBody.statusCode).toBe(400);

    const badDate = await app.inject({
      method: 'PATCH',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      headers: auth(),
      payload: { birthDate: '2020-02-31' }
    });
    expect(badDate.statusCode).toBe(400);

    const notFound = await app.inject({
      method: 'PATCH',
      url: `/families/${FAMILY}/children/${MISSING_CHILD}`,
      headers: auth(),
      payload: { displayName: 'Prueba 2' }
    });
    expect(notFound.statusCode).toBe(404);

    const ok = await app.inject({
      method: 'PATCH',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      headers: auth(),
      payload: { displayName: 'Prueba Editada', birthDate: '2019-11-20' }
    });
    expect(ok.statusCode).toBe(200);
    expect(ok.json().child).toMatchObject({
      id: CHILD_ID,
      displayName: 'Prueba Editada',
      birthDate: '2019-11-20',
      avatarLabel: 'P',
      isActive: true
    });
    expect(queries.some((q) => q.text.includes('insert into audit_entries') && q.params.includes('child.updated'))).toBe(true);

    const clearDate = await app.inject({
      method: 'PATCH',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      headers: auth(),
      payload: { birthDate: null }
    });
    expect(clearDate.statusCode).toBe(200);
    expect(clearDate.json().child.birthDate).toBeNull();
  });

  it('DELETE /children realiza soft-delete (is_active = false) sin DELETE físico y registra auditoría', async () => {
    const unauth = await app.inject({
      method: 'DELETE',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      payload: {}
    });
    expect(unauth.statusCode).toBe(401);

    mockRole = 'viewer';
    const forbidden = await app.inject({
      method: 'DELETE',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      headers: auth(),
      payload: {}
    });
    expect(forbidden.statusCode).toBe(403);

    mockRole = 'payer';
    const notFound = await app.inject({
      method: 'DELETE',
      url: `/families/${FAMILY}/children/${MISSING_CHILD}`,
      headers: auth(),
      payload: {}
    });
    expect(notFound.statusCode).toBe(404);

    const ok = await app.inject({
      method: 'DELETE',
      url: `/families/${FAMILY}/children/${CHILD_ID}`,
      headers: auth(),
      payload: {}
    });
    expect(ok.statusCode).toBe(200);
    expect(ok.json()).toEqual({ childId: CHILD_ID, isActive: false });
    expect(queries.some((q) => q.text.startsWith('update children set is_active = false'))).toBe(true);
    expect(queries.some((q) => q.text.toLowerCase().includes('delete from children'))).toBe(false);
    expect(queries.some((q) => q.text.includes('insert into audit_entries') && q.params.includes('child.deactivated'))).toBe(true);
  });

  it('GET /families/:familyId filtra hijos activos e incluye photoUrl y avatarId de miembros', async () => {
    const res = await app.inject({
      method: 'GET',
      url: `/families/${FAMILY}`,
      headers: auth()
    });
    expect(res.statusCode).toBe(200);
    const body = res.json();
    expect(queries.some((q) => q.text.includes('from children where family_id = $1 and is_active = true'))).toBe(true);
    expect(body.children).toHaveLength(1);
    expect(body.members).toEqual([
      expect.objectContaining({
        userId: USER_ID,
        displayName: 'Nombre Actualizado BD',
        photoUrl: 'https://lh3.googleusercontent.com/avatar.jpg',
        avatarId: 'adult_a'
      }),
      expect.objectContaining({
        userId: OTHER_USER,
        displayName: 'CoPadre',
        photoUrl: null,
        avatarId: 'adult_neutral'
      })
    ]);
  });

  it('GET /me lee displayName, photoUrl y avatarId frescos desde users y no del JWT viejo', async () => {
    const res = await app.inject({
      method: 'GET',
      url: '/me',
      headers: auth('JWT Desactualizado')
    });
    expect(res.statusCode).toBe(200);
    expect(res.json()).toEqual({
      user: {
        id: USER_ID,
        email: 'cesar@ejemplo.mx',
        displayName: 'Nombre Actualizado BD',
        photoUrl: 'https://lh3.googleusercontent.com/avatar.jpg',
        avatarId: 'adult_a'
      },
      activeFamilyId: FAMILY
    });
  });

  it('PATCH /me actualiza users + family_members, valida avatarId y rechaza photoUrl inseguro', async () => {
    const unauth = await app.inject({
      method: 'PATCH',
      url: '/me',
      payload: { displayName: 'Otro' }
    });
    expect(unauth.statusCode).toBe(401);

    const badAvatar = await app.inject({
      method: 'PATCH',
      url: '/me',
      headers: auth(),
      payload: { avatarId: 'invalido' }
    });
    expect(badAvatar.statusCode).toBe(400);

    const unsafePhoto = await app.inject({
      method: 'PATCH',
      url: '/me',
      headers: auth(),
      payload: { photoUrl: 'javascript:alert(1)' }
    });
    expect(unsafePhoto.statusCode).toBe(400);

    const ok = await app.inject({
      method: 'PATCH',
      url: '/me',
      headers: auth(),
      payload: { displayName: 'Cesar Nuevo', avatarId: 'adult_neutral', photoUrl: null }
    });
    expect(ok.statusCode).toBe(200);
    const body = ok.json();
    expect(body.user).toEqual({
      id: USER_ID,
      email: 'cesar@ejemplo.mx',
      displayName: 'Cesar Nuevo',
      photoUrl: null,
      avatarId: 'adult_neutral'
    });
    expect(typeof body.token).toBe('string');
    expect(queries.some((q) => q.text.startsWith('update family_members set display_name = $1'))).toBe(true);
  });

  it('DELETE /me/photo limpia photoUrl y GET /avatars/:fileName rechaza nombres inválidos', async () => {
    const del = await app.inject({
      method: 'DELETE',
      url: '/me/photo',
      headers: auth(),
      payload: {}
    });
    expect(del.statusCode).toBe(200);
    expect(del.json().user.photoUrl).toBeNull();

    const badFile = await app.inject({
      method: 'GET',
      url: '/avatars/no-es-uuid.svg'
    });
    expect(badFile.statusCode).toBe(400);
  });
});
