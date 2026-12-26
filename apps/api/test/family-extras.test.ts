import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import {
  deriveInviteStatus, inviteRef, maskInviteCode, normalizeHandover, validateHandover, pinnedBodySchema
} from '../src/familyExtras.js';

const server = readFileSync(new URL('../src/server.ts', import.meta.url), 'utf8');
const mig = readFileSync(new URL('../src/migrations/030_family_pinned_message.sql', import.meta.url), 'utf8');
const now = new Date('2026-12-26T12:00:00Z');
const future = new Date('2026-12-30T00:00:00Z');
const past = new Date('2026-12-20T00:00:00Z');

describe('invitaciones: estado derivado', () => {
  it('pending / accepted / expired / revoked', () => {
    expect(deriveInviteStatus({ is_active: true, accepted_at: null, expires_at: future }, now)).toBe('pending');
    expect(deriveInviteStatus({ is_active: false, accepted_at: now, expires_at: future }, now)).toBe('accepted');
    expect(deriveInviteStatus({ is_active: true, accepted_at: null, expires_at: past }, now)).toBe('expired');
    expect(deriveInviteStatus({ is_active: false, accepted_at: null, expires_at: future }, now)).toBe('revoked');
  });
  it('codigo enmascarado y ref no revelan el codigo', () => {
    expect(maskInviteCode('ABCD1234')).toBe('AB****34');
    expect(maskInviteCode('AB')).toBe('****');
    const ref = inviteRef('ABCD1234');
    expect(ref).toMatch(/^[0-9a-f]{16}$/);
    expect(ref).not.toContain('ABCD');
  });
  it('listado no devuelve code y revocar no audita codigo en claro', () => {
    const list = server.slice(server.indexOf("app.get('/families/:familyId/invites'"), server.indexOf("app.delete('/families/:familyId/invites/"));
    expect(list).not.toMatch(/code:\s*row\.code/);
    expect(server).toMatch(/'invite\.revoked', 'family_invites', ref\)/);
  });
});

describe('handover en config', () => {
  it('valida HH:mm 24h', () => {
    expect(validateHandover({ handover_time: '18:30' })).toEqual([]);
    expect(validateHandover({ handover_time: '24:00' })).toHaveLength(1);
    expect(validateHandover({ handover_time: '9:30' })).toHaveLength(1);
    expect(validateHandover({ handover_time: '18:60' })).toHaveLength(1);
    expect(validateHandover({ handover_place: 'x'.repeat(121) })).toHaveLength(1);
    expect(validateHandover({ child_patterns: { c1: { handover_time: 'zz' } } })).toHaveLength(1);
  });
  it('normaliza lugar vacio y conserva el resto de la config', () => {
    const cfg = { reference_date: '2026-01-05', parent_a_user_id: 'u1', handover_time: '18:00', handover_place: '  Escuela  ' };
    expect(normalizeHandover(cfg)).toEqual({ ...cfg, handover_place: 'Escuela' });
    expect(normalizeHandover({ ...cfg, handover_place: '   ' })).not.toHaveProperty('handover_place');
    expect(normalizeHandover({ ...cfg, handover_place: null })).not.toHaveProperty('handover_place');
    expect(normalizeHandover({ ...cfg, handover_time: null })).not.toHaveProperty('handover_time');
  });
  it('normalizacion es idempotente (propuesta -> confirmacion -> cambio -> aprobacion no la alteran)', () => {
    const cfg = { type: 'x', handover_time: '07:15', handover_place: 'Casa de A', child_patterns: { c1: { handover_time: '19:00', handover_place: ' Parque ' } } };
    const once = normalizeHandover(cfg);
    expect(normalizeHandover(once)).toEqual(once);
    expect((once.child_patterns as any).c1.handover_place).toBe('Parque');
  });
  it('plomeria: propuesta/cambio normalizan y confirmar/aprobar copian config sin reescribirla', () => {
    expect(server).toMatch(/normalizeHandover\(val\.config\)/);
    expect(server).toMatch(/normalizeHandover\(val\.new_config\)/);
    const confirm = server.slice(server.indexOf("custody/confirm'"), server.indexOf("custody/cancel'"));
    expect(confirm).not.toMatch(/config/);
    const approve = server.slice(server.indexOf("custody/change-request/:requestId'"), server.indexOf('CUSTODY SWAPS'));
    expect(approve).toMatch(/cr\.new_config/);
    expect(approve).not.toMatch(/handover/);
  });
  it('lugar nunca en push ni auditoria', () => {
    const custody = server.slice(server.indexOf('CUSTODY ARRANGEMENT ROUTES'), server.indexOf('CUSTODY SWAPS'));
    expect(custody).not.toMatch(/handover_place/);
  });
});

describe('mensaje fijado', () => {
  it('migracion 030: columnas, CHECK todo-o-nada, indice, sin BEGIN/COMMIT', () => {
    expect(mig).toMatch(/pinned_message_id uuid REFERENCES chat_messages\(id\)/);
    expect(mig).toMatch(/pinned_by_user_id uuid REFERENCES users\(id\)/);
    expect(mig).toMatch(/pinned_at timestamptz/);
    expect(mig).toMatch(/CHECK/);
    expect(mig).toMatch(/CREATE INDEX IF NOT EXISTS families_pinned_message_idx/);
    expect(mig).not.toMatch(/^\s*(BEGIN|COMMIT)\b/im);
  });
  it('body exige uuid', () => {
    expect(pinnedBodySchema.safeParse({ messageId: 'x' }).success).toBe(false);
    expect(pinnedBodySchema.safeParse({ messageId: '3f0c1c52-8c1d-4a53-9c1e-2f6f6f6f6f6f' }).success).toBe(true);
  });
  it('API valida pertenencia a la familia y auditoria sin texto', () => {
    const put = server.slice(server.indexOf("app.put('/families/:familyId/chat/pinned'"), server.indexOf("app.get('/families/:familyId/chat/unread'"));
    expect(put).toMatch(/id = \$1 and family_id = \$2/);
    expect(put).toMatch(/requireActiveMember/);
    expect(put).toMatch(/'chat\.pinned', 'chat_messages', messageId\)/);
    expect(put).not.toMatch(/content/);
  });
});
