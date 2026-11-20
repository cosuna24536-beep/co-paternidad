/**
 * Aviso de cambio de turno: cada ~30 min revisa los regimenes activos y, a partir de las
 * 07:00 (hora de Mexico), avisa una sola vez por familia y dia a los DOS progenitores
 * cuando algun hijo cambia de progenitor respecto a ayer.
 */
import { localParts, planShiftNotices, type Cfg, type ShiftNotice } from './custodyLogic.js';

interface Db {
  query: (sql: string, params?: unknown[]) => Promise<{ rows: any[] }>;
}
type Send = (token: string | null, p: { title: string; body: string; data?: Record<string, string> }) => Promise<void>;

export const SHIFT_NOTICE_FROM_HOUR = 7;

export async function runShiftNotices(db: Db, send: Send, now: Date = new Date()): Promise<number> {
  const { ymd, hour } = localParts(now);
  if (hour < SHIFT_NOTICE_FROM_HOUR) return 0;

  const arrs = await db.query(
    `select family_id, arrangement_type, config, proposed_by_user_id
       from custody_arrangements where status = 'active' and arrangement_type <> 'flexible'`
  );
  let sent = 0;
  for (const arr of arrs.rows) {
    const familyId: string = arr.family_id;
    const done = await db.query(
      `select 1 from audit_entries where family_id = $1 and action = 'custody_shift_notified' and resource_id = $2 limit 1`,
      [familyId, ymd]
    );
    if (done.rows.length) continue;

    const [members, kids, hols, swaps] = await Promise.all([
      db.query(
        `select fm.user_id as id, u.display_name as name, u.fcm_token as token
           from family_members fm join users u on u.id = fm.user_id
          where fm.family_id = $1 and fm.role in ('payer','coParent') and fm.is_active = true`,
        [familyId]
      ),
      db.query(`select id, display_name as name from children where family_id = $1 and is_active = true order by created_at`, [familyId]),
      db.query(
        `select to_char(start_date,'YYYY-MM-DD') as start_date, to_char(end_date,'YYYY-MM-DD') as end_date, assigned_to
           from custody_holiday_periods where family_id = $1`,
        [familyId]
      ),
      db.query(
        `select original_date::text as original_date, proposed_date::text as proposed_date
           from custody_swap_requests where family_id = $1 and status = 'accepted'
            and (original_date between ($2::date - 1) and $2::date or proposed_date between ($2::date - 1) and $2::date)`,
        [familyId, ymd]
      )
    ]);
    if (members.rows.length !== 2) continue;
    const config = (arr.config ?? {}) as Cfg;
    const aId = (config.parent_a_user_id as string | undefined) ?? members.rows[0].id;

    const notices: ShiftNotice[] = planShiftNotices({
      familyId, ymd, type: arr.arrangement_type, config, aId,
      parents: members.rows.map((m) => ({ id: m.id, name: m.name })),
      children: kids.rows.map((k) => ({ id: k.id, name: k.name })),
      holidays: hols.rows,
      swaps: swaps.rows
    });
    if (!notices.length) continue;

    await db.query(
      `insert into audit_entries (family_id, actor_user_id, action, resource_type, resource_id, metadata)
       values ($1, $2, 'custody_shift_notified', 'custody_shift', $3, '{}')`,
      [familyId, arr.proposed_by_user_id, ymd]
    );
    for (const n of notices) {
      const token = members.rows.find((m) => m.id === n.userId)?.token ?? null;
      await send(token, { title: n.title, body: n.body, data: n.data });
      sent++;
    }
  }
  return sent;
}
