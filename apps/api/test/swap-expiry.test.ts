import { describe, expect, it } from 'vitest';
import { resolveSwapExpiry } from '../src/swapExpiry.js';

const now = new Date('2026-11-19T12:00:00Z');

describe('resolveSwapExpiry', () => {
  it('usa expires_at del cliente (medianoche local menos 24 h)', () => {
    const r = resolveSwapExpiry('2026-11-27', '2026-11-26T06:00:00.000Z', now)!;
    expect(r.toISOString()).toBe('2026-11-26T06:00:00.000Z');
  });
  it('sin expires_at conserva el calculo UTC', () => {
    expect(resolveSwapExpiry('2026-11-27', undefined, now)!.toISOString()).toBe('2026-11-26T00:00:00.000Z');
  });
  it('expires_at pasado o basura cae al calculo UTC', () => {
    expect(resolveSwapExpiry('2026-11-27', '2026-11-01T00:00:00Z', now)!.toISOString()).toBe('2026-11-26T00:00:00.000Z');
    expect(resolveSwapExpiry('2026-11-27', 'x', now)!.toISOString()).toBe('2026-11-26T00:00:00.000Z');
  });
  it('expires_at muy posterior al dia pedido se ignora', () => {
    expect(resolveSwapExpiry('2026-11-27', '2027-01-01T00:00:00Z', now)!.toISOString()).toBe('2026-11-26T00:00:00.000Z');
  });
  it('dia cercano: now + 4 h; dia pasado: null', () => {
    expect(resolveSwapExpiry('2026-11-20', null, now)!.toISOString()).toBe('2026-11-19T16:00:00.000Z');
    expect(resolveSwapExpiry('2026-11-10', null, now)).toBeNull();
  });
});
