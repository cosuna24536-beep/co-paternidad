/**
 * Logica pura de custodia en el servidor: turno por dia (con regimen por hijo,
 * festivos e intercambios aceptados) y plan de avisos de cambio de turno.
 * Sin base de datos ni red.
 */

export type Cfg = Record<string, unknown>;

export const SHIFT_TZ = 'America/Mexico_City';

export function calcTurno(type: string, config: Cfg, date: Date): { parentUserId: string } | null {
  if (type === 'flexible') return null;

  if (type === 'custom') {
    // Patrones nuevos de la app: config.cycle (1 = progenitor A) desde reference_date.
    const cycle = config.cycle;
    const refStr = config.reference_date as string | undefined;
    const aId = config.parent_a_user_id as string | undefined;
    if (!Array.isArray(cycle) || cycle.length === 0 || !refStr || !aId) return null;
    const ref = new Date(refStr + 'T00:00:00Z');
    const target = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
    const diff = Math.floor((target.getTime() - ref.getTime()) / 86400000);
    const isA = cycle[((diff % cycle.length) + cycle.length) % cycle.length];
    const pid = isA === 1 || isA === true ? aId : (config.parent_b_user_id as string | undefined);
    return pid ? { parentUserId: pid } : null;
  }

  if (type === 'fixed_days') {
    const dow = date.getDay(); // 0=Sun
    const dayNum = dow === 0 ? 7 : dow; // convert to 1=Mon...7=Sun
    const aDays = (config.parent_a_days as number[]) ?? [];
    const bDays = (config.parent_b_days as number[]) ?? [];
    if (aDays.includes(dayNum)) return { parentUserId: config.parent_a_user_id as string };
    if (bDays.includes(dayNum)) return { parentUserId: config.parent_b_user_id as string };
    return null;
  }

  const refDateStr = config.reference_date as string;
  const parentAId = config.parent_a_user_id as string;
  if (!refDateStr || !parentAId) return null;

  const refDate = new Date(refDateStr + 'T00:00:00Z');
  const targetDate = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()));
  const diffDays = Math.floor((targetDate.getTime() - refDate.getTime()) / 86400000);

  if (type === 'alternating_weeks') {
    const cycleWeek = Math.floor(diffDays / 7);
    const isParentA = ((cycleWeek % 2) + 2) % 2 === 0;
    const pid = isParentA ? parentAId : (config.parent_b_user_id as string ?? '');
    return pid ? { parentUserId: pid } : null;
  }

  if (type === '5_2_2_5') {
    const dayInCycle = ((diffDays % 14) + 14) % 14;
    // Days 0-4 → A(5), Days 5-6 → B(2), Days 7-8 → A(2), Days 9-13 → B(5)
    const isParentA = dayInCycle <= 4 || (dayInCycle >= 7 && dayInCycle <= 8);
    const pid = isParentA ? parentAId : (config.parent_b_user_id as string ?? '');
    return pid ? { parentUserId: pid } : null;
  }

  return null;
}

/** Fecha local (sin hora) a partir de 'YYYY-MM-DD'; independiente de la zona del servidor. */
export function dateFromYmd(ymd: string): Date {
  const [y, m, d] = ymd.split('-').map(Number);
  return new Date(y, m - 1, d);
}

export function addDaysYmd(ymd: string, n: number): string {
  const d = dateFromYmd(ymd);
  d.setDate(d.getDate() + n);
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

/** Fecha y hora de pared en [tz] para el instante [now]. */
export function localParts(now: Date, tz: string = SHIFT_TZ): { ymd: string; hour: number } {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: tz, year: 'numeric', month: '2-digit', day: '2-digit', hour: '2-digit', hourCycle: 'h23'
  }).formatToParts(now);
  const get = (t: string) => parts.find((p) => p.type === t)!.value;
  return { ymd: `${get('year')}-${get('month')}-${get('day')}`, hour: Number(get('hour')) };
}

/**
 * Regimen efectivo de un hijo. config.child_patterns[childId] = { arrangement_type, cycle,
 * reference_date, ... } reemplaza el patron del regimen familiar; lo demas (progenitor A) se hereda.
 */
export function patternFor(type: string, config: Cfg, childId: string | null): { type: string; config: Cfg } {
  const all = config.child_patterns;
  const own = childId && all && typeof all === 'object' ? (all as Record<string, unknown>)[childId] : null;
  const { child_patterns: _omit, ...base } = config;
  if (own && typeof own === 'object') {
    const { arrangement_type, ...rest } = own as Cfg;
    return { type: typeof arrangement_type === 'string' ? arrangement_type : type, config: { ...base, ...rest } };
  }
  return { type, config: base };
}

export interface HolidayRow { start_date: string; end_date: string; assigned_to: string }
export interface SwapRow { original_date: string; proposed_date: string | null }

/**
 * Dueno real de un festivo. assigned_to: 'user:<id>' (por nombre), 'parentA'/'parentB'
 * (progenitor A/B reales del regimen) o regla por anio: even_a_odd_b / even_b_odd_a.
 */
export function holidayOwner(h: HolidayRow, aId: string, bId: string): string | null {
  const v = h.assigned_to;
  if (v.startsWith('user:')) {
    const id = v.slice(5);
    return id === aId || id === bId ? id : null;
  }
  if (v === 'parentA') return aId;
  if (v === 'parentB') return bId;
  const even = Number(h.start_date.slice(0, 4)) % 2 === 0;
  if (v === 'even_a_odd_b') return even ? aId : bId;
  if (v === 'even_b_odd_a') return even ? bId : aId;
  return null;
}

export interface OwnerInput {
  type: string;
  config: Cfg;
  aId: string;
  bId: string;
  childId: string | null;
  ymd: string;
  holidays: HolidayRow[];
  swaps: SwapRow[];
}

/** Con quien esta el hijo ese dia (festivo > patron del hijo > intercambio aceptado). */
export function ownerOnDay(i: OwnerInput): string | null {
  const h = i.holidays.find((x) => i.ymd >= x.start_date && i.ymd <= x.end_date);
  if (h) return holidayOwner(h, i.aId, i.bId);
  const p = patternFor(i.type, i.config, i.childId);
  const t = calcTurno(p.type, { ...p.config, parent_a_user_id: i.aId, parent_b_user_id: i.bId }, dateFromYmd(i.ymd));
  if (!t) return null;
  const swapped = i.swaps.some((s) => s.original_date === i.ymd || s.proposed_date === i.ymd);
  if (!swapped) return t.parentUserId;
  return t.parentUserId === i.aId ? i.bId : i.aId;
}

export interface ShiftPlanInput {
  familyId: string;
  ymd: string;
  type: string;
  config: Cfg;
  parents: { id: string; name: string }[]; // exactamente 2
  aId: string;
  children: { id: string; name: string }[];
  holidays: HolidayRow[];
  swaps: SwapRow[];
}

export interface ShiftNotice {
  userId: string;
  title: string;
  body: string;
  data: Record<string, string>;
}

function joinNames(names: string[]): string {
  if (names.length <= 1) return names[0] ?? '';
  return `${names.slice(0, -1).join(', ')} y ${names[names.length - 1]}`;
}

const dm = (ymd: string) => `${ymd.slice(8, 10)}/${ymd.slice(5, 7)}`;

/**
 * Avisos de cambio de turno para el dia [ymd]: un hijo "cambia" si hoy esta con otro
 * progenitor que ayer. Devuelve un aviso por progenitor (ambos), vacio si no cambia nada.
 */
export function planShiftNotices(i: ShiftPlanInput): ShiftNotice[] {
  if (i.parents.length !== 2) return [];
  const bId = i.parents.find((p) => p.id !== i.aId)?.id;
  if (!bId) return [];
  const nameOf = (id: string) => i.parents.find((p) => p.id === id)?.name ?? 'el otro progenitor';
  const prev = addDaysYmd(i.ymd, -1);
  const scope = i.children.length ? i.children : [{ id: null as string | null, name: '' }];

  const groups = new Map<string, string[]>(); // nuevo dueno -> hijos
  for (const c of scope) {
    const base = { type: i.type, config: i.config, aId: i.aId, bId, childId: c.id, holidays: i.holidays, swaps: i.swaps };
    const today = ownerOnDay({ ...base, ymd: i.ymd });
    const before = ownerOnDay({ ...base, ymd: prev });
    if (!today || !before || today === before) continue;
    groups.set(today, [...(groups.get(today) ?? []), c.name]);
  }
  if (groups.size === 0) return [];

  const swap = i.swaps.find((s) => s.original_date === i.ymd || s.proposed_date === i.ymd);
  const swapText = swap
    ? ` Intercambio aceptado: ${dm(swap.original_date)}${swap.proposed_date ? ` por ${dm(swap.proposed_date)}` : ''}.`
    : '';

  return i.parents.map((p) => {
    const parts: string[] = [];
    for (const [owner, names] of groups) {
      const kids = joinNames(names.filter(Boolean));
      const plural = names.filter(Boolean).length > 1;
      if (owner === p.id) parts.push(kids ? `${kids} ${plural ? 'pasan' : 'pasa'} contigo` : 'Hoy te toca a ti');
      else parts.push(kids ? `${kids} ${plural ? 'pasan' : 'pasa'} con ${nameOf(owner)}` : `Hoy le toca a ${nameOf(owner)}`);
    }
    return {
      userId: p.id,
      title: 'Cambio de turno hoy',
      body: `${parts.join('. ')}.${swapText}`,
      data: { type: 'custody_shift', family_id: i.familyId, date: i.ymd }
    };
  });
}
