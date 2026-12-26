import { createHash } from 'node:crypto';
import { z } from 'zod';

// ── Invitaciones (family_invites existente, sin migracion) ──────────────────

export type InviteStatus = 'pending' | 'accepted' | 'expired' | 'revoked';

export function deriveInviteStatus(
  row: { is_active: boolean; accepted_at: Date | null; expires_at: Date },
  now: Date = new Date()
): InviteStatus {
  if (row.accepted_at) return 'accepted';
  if (!row.is_active) return 'revoked';
  if (row.expires_at.getTime() < now.getTime()) return 'expired';
  return 'pending';
}

/** Referencia opaca (16 hex de sha256) para revocar sin exponer el codigo. */
export function inviteRef(code: string): string {
  return createHash('sha256').update(code, 'utf8').digest('hex').slice(0, 16);
}

export function maskInviteCode(code: string): string {
  return code.length <= 4 ? '****' : `${code.slice(0, 2)}****${code.slice(-2)}`;
}

export const inviteRefSchema = z.string().regex(/^[0-9a-f]{16}$/);

// ── Hora/lugar de intercambio dentro de config jsonb ────────────────────────

export const handoverTimeSchema = z.string().regex(/^([01]\d|2[0-3]):[0-5]\d$/);
export const handoverPlaceSchema = z.string().trim().max(120);

/** Valida handover_time/handover_place (top-level y por hijo en child_patterns). Devuelve mensajes de error. */
export function validateHandover(config: Record<string, unknown>): { path: (string | number)[]; message: string }[] {
  const issues: { path: (string | number)[]; message: string }[] = [];
  const check = (obj: Record<string, unknown>, base: (string | number)[]) => {
    if (obj.handover_time != null && !handoverTimeSchema.safeParse(obj.handover_time).success) {
      issues.push({ path: [...base, 'handover_time'], message: 'handover_time debe ser HH:mm (24h)' });
    }
    if (obj.handover_place != null && !handoverPlaceSchema.safeParse(obj.handover_place).success) {
      issues.push({ path: [...base, 'handover_place'], message: 'handover_place invalido (max 120)' });
    }
  };
  check(config, []);
  const cp = config.child_patterns;
  if (cp && typeof cp === 'object') {
    for (const [childId, v] of Object.entries(cp as Record<string, unknown>)) {
      if (v && typeof v === 'object') check(v as Record<string, unknown>, ['child_patterns', childId]);
    }
  }
  return issues;
}

/** Limpia handover_place (trim; vacio/null = ausente) y handover_time null = ausente. No toca otras claves. */
export function normalizeHandover(config: Record<string, unknown>): Record<string, unknown> {
  const clean = (obj: Record<string, unknown>) => {
    const out = { ...obj };
    if (typeof out.handover_place === 'string') {
      const t = out.handover_place.trim();
      if (t) out.handover_place = t; else delete out.handover_place;
    } else if (out.handover_place == null) delete out.handover_place;
    if (out.handover_time == null) delete out.handover_time;
    return out;
  };
  const out = clean(config);
  const cp = out.child_patterns;
  if (cp && typeof cp === 'object') {
    out.child_patterns = Object.fromEntries(
      Object.entries(cp as Record<string, unknown>).map(([k, v]) =>
        [k, v && typeof v === 'object' ? clean(v as Record<string, unknown>) : v])
    );
  }
  return out;
}

// ── Mensaje fijado ──────────────────────────────────────────────────────────

export const pinnedBodySchema = z.object({ messageId: z.string().uuid() });
