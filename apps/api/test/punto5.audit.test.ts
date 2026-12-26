import { beforeAll, describe, expect, it } from 'vitest';

process.env.NODE_ENV = 'test';
process.env.DATABASE_URL = process.env.DATABASE_URL || 'postgresql://postgres:postgres@localhost:5433/coparenting_audit';
process.env.JWT_SECRET = process.env.JWT_SECRET || '223eb96bee9ff08e274ec0d46fa55f4824299ef264d978dc00bf3d1cf8249a92';
process.env.REVENUECAT_WEBHOOK_AUTH_HEADER = process.env.REVENUECAT_WEBHOOK_AUTH_HEADER || 'Bearer e8dce08b3f7a51e77ecc1167511499212d988f377fc83d4a';

const { app } = await import('../src/server.js');
const { pool } = await import('../src/db.js');

// Punto 5: mensaje fijado sincronizado, invitaciones con estado real, hora/lugar de intercambio.
describe('Punto 5 E2E: fijado, invitaciones y handover', () => {
  const stamp = Date.now();
  let tokA = '', tokB = '', tokC = '', famId = '', otherFamId = '';
  let uidA = '', uidB = '';
  let msgId = '', foreignMsgId = '';
  const h = (t: string) => ({ authorization: `Bearer ${t}` });
  const call = (method: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE', url: string, token: string, payload?: unknown) =>
    app.inject({ method, url, headers: h(token), payload: payload as any });

  beforeAll(async () => {
    await app.ready();
    const reg = async (n: string) => {
      const r = await app.inject({ method: 'POST', url: '/auth/register', payload: { displayName: n, email: `p5.${n}.${stamp}@coparenting.mx`, password: 'PasswordSeguro123!' } });
      expect(r.statusCode).toBe(200);
      return r.json() as { token: string; user: { id: string } };
    };
    const a = await reg('a'); const b = await reg('b'); const c = await reg('c');
    tokA = a.token; tokB = b.token; tokC = c.token; uidA = a.user?.id; uidB = b.user?.id;
    const fam = await call('POST', '/families', tokA, { displayName: 'A', familyName: 'F5', childName: 'H' });
    famId = fam.json().familyId;
    const fam2 = await call('POST', '/families', tokC, { displayName: 'C', familyName: 'F5otra', childName: 'H' });
    otherFamId = fam2.json().familyId;
    const inv = await call('POST', `/families/${famId}/invites`, tokA);
    expect(inv.statusCode).toBe(200);
    const join = await call('POST', '/families/join', tokB, { inviteCode: inv.json().code, displayName: 'B' });
    expect(join.statusCode).toBe(200);
    const m1 = await call('POST', `/families/${famId}/chat`, tokA, { content: 'Recoge a las 6 en la escuela' });
    msgId = m1.json().messageId;
    const m2 = await call('POST', `/families/${otherFamId}/chat`, tokC, { content: 'otro' });
    foreignMsgId = m2.json().messageId;
  });

  it('A: fijar, leer en GET familia (ambos), desfijar, idempotente', async () => {
    expect((await call('GET', `/families/${famId}`, tokA)).json().pinnedMessage).toBeNull();
    const put = await call('PUT', `/families/${famId}/chat/pinned`, tokB, { messageId: msgId });
    expect(put.statusCode).toBe(200);
    for (const t of [tokA, tokB]) {
      const pm = (await call('GET', `/families/${famId}`, t)).json().pinnedMessage;
      expect(pm.id).toBe(msgId);
      expect(pm.content).toBe('Recoge a las 6 en la escuela');
      expect(pm.pinnedByUserId).toBe(uidB);
      expect(pm.pinnedAt).toBeTruthy();
    }
    const del = await call('DELETE', `/families/${famId}/chat/pinned`, tokA);
    expect(del.json()).toEqual({ pinned: false });
    expect((await call('GET', `/families/${famId}`, tokB)).json().pinnedMessage).toBeNull();
    expect((await call('DELETE', `/families/${famId}/chat/pinned`, tokA)).statusCode).toBe(200);
  });

  it('A: no-miembro 403, mensaje de otra familia 404, body invalido 400, sin token 401', async () => {
    expect((await call('PUT', `/families/${famId}/chat/pinned`, tokC, { messageId: msgId })).statusCode).toBe(403);
    expect((await call('DELETE', `/families/${famId}/chat/pinned`, tokC)).statusCode).toBe(403);
    expect((await call('PUT', `/families/${famId}/chat/pinned`, tokA, { messageId: foreignMsgId })).statusCode).toBe(404);
    expect((await call('PUT', `/families/${famId}/chat/pinned`, tokA, { messageId: 'x' })).statusCode).toBe(400);
    expect((await app.inject({ method: 'PUT', url: `/families/${famId}/chat/pinned`, payload: { messageId: msgId } })).statusCode).toBe(401);
  });

  it('A: auditoria sin texto del mensaje y CHECK todo-o-nada en DB', async () => {
    await call('PUT', `/families/${famId}/chat/pinned`, tokA, { messageId: msgId });
    await call('DELETE', `/families/${famId}/chat/pinned`, tokA);
    const rows = await pool.query(`select action, resource_id, metadata::text as meta from audit_entries where family_id = $1 and action in ('chat.pinned','chat.unpinned')`, [famId]);
    expect(rows.rows.map((r) => r.action).sort()).toContain('chat.pinned');
    expect(JSON.stringify(rows.rows)).not.toContain('escuela');
    await expect(pool.query(`update families set pinned_message_id = $2 where id = $1`, [famId, msgId])).rejects.toThrow(/families_pinned_all_or_none/);
  });

  it('B: listado sin codigo en claro, estados reales y revocacion idempotente', async () => {
    const inv = await call('POST', `/families/${famId}/invites`, tokA);
    const code: string = inv.json().code;
    const list = await call('GET', `/families/${famId}/invites`, tokA);
    expect(list.statusCode).toBe(200);
    expect(list.body).not.toContain(code);
    const invites = list.json().invites as { ref: string; status: string; maskedCode: string }[];
    expect(invites.some((i) => i.status === 'accepted')).toBe(true);
    const pending = invites.find((i) => i.status === 'pending')!;
    expect(pending.maskedCode).toMatch(/^[0-9A-F]{2}\*{4}[0-9A-F]{2}$/);
    expect(JSON.stringify(invites)).not.toContain(code);
    const r1 = await call('DELETE', `/families/${famId}/invites/${pending.ref}`, tokA);
    expect(r1.json().revoked).toBe(true);
    expect((await call('DELETE', `/families/${famId}/invites/${pending.ref}`, tokA)).statusCode).toBe(200);
    const after = (await call('GET', `/families/${famId}/invites`, tokA)).json().invites as { ref: string; status: string }[];
    expect(after.find((i) => i.ref === pending.ref)!.status).toBe('revoked');
    const joinRevoked = await call('POST', '/families/join', tokC, { inviteCode: code, displayName: 'C' });
    expect(joinRevoked.statusCode).toBe(400);
    const acc = invites.find((i) => i.status === 'accepted')!;
    expect((await call('DELETE', `/families/${famId}/invites/${acc.ref}`, tokA)).statusCode).toBe(409);
    expect((await call('DELETE', `/families/${famId}/invites/0000000000000000`, tokA)).statusCode).toBe(404);
    expect((await call('GET', `/families/${famId}/invites`, tokC)).statusCode).toBe(403);
    const audit = await pool.query(`select resource_id, metadata::text as meta from audit_entries where family_id = $1 and action = 'invite.revoked'`, [famId]);
    expect(audit.rows).toHaveLength(1);
    expect(JSON.stringify(audit.rows)).not.toContain(code);
  });

  it('C: handover se valida y viaja en propuesta, confirmacion, cambio y aprobacion', async () => {
    const cfg = { reference_date: '2026-12-21', parent_a_user_id: uidA, handover_time: '18:30', handover_place: '  Escuela  ' };
    const bad = await call('POST', `/families/${famId}/custody`, tokA, { arrangement_type: 'alternating_weeks', config: { ...cfg, handover_time: '25:00' } });
    expect(bad.statusCode).toBe(400);
    const prop = await call('POST', `/families/${famId}/custody`, tokA, { arrangement_type: 'alternating_weeks', config: cfg });
    expect(prop.statusCode).toBe(201);
    let arr = (await call('GET', `/families/${famId}/custody`, tokB)).json().arrangement;
    expect(arr.status).toBe('pending');
    expect(arr.config.handover_time).toBe('18:30');
    expect(arr.config.handover_place).toBe('Escuela');
    expect((await call('POST', `/families/${famId}/custody/confirm`, tokB)).statusCode).toBe(200);
    arr = (await call('GET', `/families/${famId}/custody`, tokA)).json().arrangement;
    expect(arr.status).toBe('active');
    expect(arr.config.handover_time).toBe('18:30');
    expect(arr.config.handover_place).toBe('Escuela');
    const cr = await call('POST', `/families/${famId}/custody/change-request`, tokB, {
      new_arrangement_type: 'alternating_weeks',
      new_config: { ...cfg, handover_time: '07:15', handover_place: '' }
    });
    expect(cr.statusCode).toBe(201);
    const pend = (await call('GET', `/families/${famId}/custody`, tokA)).json().pending_change_request;
    expect(pend.new_config.handover_time).toBe('07:15');
    expect(pend.new_config).not.toHaveProperty('handover_place');
    expect((await call('PATCH', `/families/${famId}/custody/change-request/${pend.id}`, tokA, { action: 'approve' })).statusCode).toBe(200);
    arr = (await call('GET', `/families/${famId}/custody`, tokB)).json().arrangement;
    expect(arr.config.handover_time).toBe('07:15');
    expect(arr.config).not.toHaveProperty('handover_place');
    const audit = await pool.query(`select action, metadata::text as meta from audit_entries where family_id = $1 and action like 'custody_%'`, [famId]);
    expect(JSON.stringify(audit.rows)).not.toContain('Escuela');
  });
});
