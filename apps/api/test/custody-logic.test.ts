import { describe, expect, it } from 'vitest';
import { holidayOwner, localParts, ownerOnDay, patternFor, planShiftNotices } from '../src/custodyLogic.js';
import { runShiftNotices } from '../src/shiftNotifier.js';

const A = 'aaaaaaaa-0000-0000-0000-000000000001';
const B = 'bbbbbbbb-0000-0000-0000-000000000002';
const parents = [{ id: A, name: 'Ana' }, { id: B, name: 'Beto' }];

// Familia: semanas alternas desde 2026-11-02 (lunes). Leo sigue ese; Sofi tiene 2-2-3 propio.
const config = {
  reference_date: '2026-11-02',
  parent_a_user_id: A,
  child_patterns: {
    sofi: { arrangement_type: 'custom', cycle: [1, 1, 0, 0, 1, 1, 1, 0, 0, 1, 1, 0, 0, 0], reference_date: '2026-11-02' }
  }
};
const base = { type: 'alternating_weeks', config, aId: A, bId: B, holidays: [], swaps: [] };

describe('turno por hijo', () => {
  it('cada hijo usa su propio patron', () => {
    // 2026-11-04 (dia 2 del ciclo): familia = A (semana 0); Sofi 2-2-3 dia 2 = B
    expect(ownerOnDay({ ...base, childId: 'leo', ymd: '2026-11-04' })).toBe(A);
    expect(ownerOnDay({ ...base, childId: 'sofi', ymd: '2026-11-04' })).toBe(B);
  });
  it('patternFor sin override devuelve el regimen familiar', () => {
    expect(patternFor('alternating_weeks', config, 'leo').type).toBe('alternating_weeks');
    expect(patternFor('alternating_weeks', config, 'sofi').type).toBe('custom');
  });
  it('intercambio aceptado invierte el dia', () => {
    const swaps = [{ original_date: '2026-11-04', proposed_date: '2026-11-11' }];
    expect(ownerOnDay({ ...base, swaps, childId: 'leo', ymd: '2026-11-04' })).toBe(B);
  });
});

describe('festivos', () => {
  const h = (assigned_to: string, start_date = '2026-12-25') => ({ start_date, end_date: start_date, assigned_to });
  it('por nombre: user:<id> es ese padre sin importar quien lo ve', () => {
    expect(holidayOwner(h(`user:${B}`), A, B)).toBe(B);
    expect(holidayOwner(h('user:cccccccc-0000-0000-0000-000000000003'), A, B)).toBeNull();
  });
  it('regla por anio con padres reales', () => {
    expect(holidayOwner(h('even_a_odd_b', '2026-12-25'), A, B)).toBe(A);
    expect(holidayOwner(h('even_a_odd_b', '2027-12-25'), A, B)).toBe(B);
    expect(holidayOwner(h('even_b_odd_a', '2026-12-25'), A, B)).toBe(B);
  });
  it('el festivo manda sobre el patron', () => {
    const holidays = [h(`user:${B}`, '2026-11-04')];
    expect(ownerOnDay({ ...base, holidays, childId: 'leo', ymd: '2026-11-04' })).toBe(B);
  });
});

describe('aviso de cambio de turno', () => {
  const plan = (ymd: string, over = {}) =>
    planShiftNotices({ familyId: 'f1', ymd, type: 'alternating_weeks', config, parents, aId: A,
      children: [{ id: 'leo', name: 'Leo' }, { id: 'sofi', name: 'Sofi' }], holidays: [], swaps: [], ...over });

  it('avisa a los dos progenitores con a quien le toca', () => {
    // 2026-11-09 lunes: Leo pasa de A a B (semana nueva); Sofi (2-2-3 propio) tambien: ayer A, hoy B
    const n = plan('2026-11-09', { children: [{ id: 'leo', name: 'Leo' }] });
    expect(n).toHaveLength(2);
    const toA = n.find((x) => x.userId === A)!;
    const toB = n.find((x) => x.userId === B)!;
    expect(toA.body).toBe('Leo pasa con Beto.');
    expect(toB.body).toBe('Leo pasa contigo.');
    expect(toA.title).toBe('Cambio de turno hoy');
    expect(toA.data).toMatchObject({ type: 'custody_shift', family_id: 'f1', date: '2026-11-09' });
  });
  it('varios hijos juntos', () => {
    expect(plan('2026-11-09')[0].body).toBe('Leo y Sofi pasan con Beto.');
  });
  it('sin cambio no avisa', () => {
    expect(plan('2026-11-05', { children: [{ id: 'leo', name: 'Leo' }] })).toEqual([]);
  });
  it('incluye datos del intercambio aceptado', () => {
    // 10/11 era de Beto; con el intercambio aceptado pasa a Ana, asi que hoy hay cambio
    const swaps = [{ original_date: '2026-11-10', proposed_date: '2026-11-17' }];
    const n = plan('2026-11-10', { swaps, children: [{ id: 'leo', name: 'Leo' }] });
    expect(n.find((x) => x.userId === B)!.body).toBe('Leo pasa con Ana. Intercambio aceptado: 10/11 por 17/11.');
  });
});

describe('runShiftNotices', () => {
  const rows = (sql: string) => {
    if (sql.includes('from custody_arrangements')) return [{ family_id: 'f1', arrangement_type: 'alternating_weeks', config, proposed_by_user_id: A }];
    if (sql.includes("action = 'custody_shift_notified'")) return audit.length ? [{}] : [];
    if (sql.includes('from family_members')) return [{ id: A, name: 'Ana', token: 'tA' }, { id: B, name: 'Beto', token: 'tB' }];
    if (sql.includes('from children')) return [{ id: 'leo', name: 'Leo' }];
    return [];
  };
  const audit: string[] = [];
  const db = { query: async (sql: string) => { if (sql.includes('insert into audit_entries')) audit.push('x'); return { rows: rows(sql) }; } };

  it('no envia antes de las 07:00 locales', async () => {
    const sent: string[] = [];
    // 2026-11-09 12:00 UTC = 06:00 en Mexico
    expect(await runShiftNotices(db, async (t) => { sent.push(String(t)); }, new Date('2026-11-09T12:00:00Z'))).toBe(0);
    expect(sent).toEqual([]);
  });
  it('envia a ambos una sola vez por dia', async () => {
    const sent: string[] = [];
    const send = async (t: string | null) => { sent.push(String(t)); };
    const at = new Date('2026-11-09T15:00:00Z'); // 09:00 Mexico
    expect(localParts(at).ymd).toBe('2026-11-09');
    expect(await runShiftNotices(db, send, at)).toBe(2);
    expect(sent.sort()).toEqual(['tA', 'tB']);
    expect(await runShiftNotices(db, send, at)).toBe(0); // dedupe por audit
  });
});
