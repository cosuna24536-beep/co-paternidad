import { CUSTODY_EXCHANGES, formatMxn } from '../data/mockData';
import type { Expense } from '../types';
import { computeAdjustedBalance } from './financialHealth';

export type AndroidHapticKind =
  | 'tap'
  | 'confirm'
  | 'warning'
  | 'longPress'
  | 'refresh'
  | 'key';

const HAPTIC_PATTERNS: Record<AndroidHapticKind, number | number[]> = {
  tap: 10,
  key: 8,
  confirm: [14, 28, 18],
  warning: [22, 36, 22],
  longPress: 24,
  refresh: [10, 22, 14],
};

/**
 * Triggers native Android vibration feedback via navigator.vibrate
 * when supported and when prefers-reduced-motion is not active.
 */
export function triggerAndroidHaptic(kind: AndroidHapticKind = 'tap'): void {
  if (typeof window === 'undefined' || typeof navigator === 'undefined') return;
  if (
    window.matchMedia &&
    window.matchMedia('(prefers-reduced-motion: reduce)').matches
  ) {
    return;
  }
  try {
    if (typeof navigator.vibrate === 'function') {
      navigator.vibrate(HAPTIC_PATTERNS[kind]);
    }
  } catch {
    // Ignore silently on browsers without vibration permission
  }
}

/**
 * Attaches a global passive pointerdown listener so every Liquid Glass card
 * emits a subtle optical Touch Sheen ripple centered on the user's finger.
 */
export function installGlobalTouchSheen(): () => void {
  if (typeof window === 'undefined' || typeof document === 'undefined') {
    return () => {};
  }

  const timers = new WeakMap<HTMLElement, number>();

  const onPointerDown = (e: PointerEvent) => {
    if (
      window.matchMedia &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches
    ) {
      return;
    }
    const target = e.target as HTMLElement | null;
    if (!target) return;
    const card = target.closest<HTMLElement>(
      '.ui-card, .ui-card-interactive, .ui-glass-hero'
    );
    if (!card) return;

    const rect = card.getBoundingClientRect();
    if (rect.width <= 0 || rect.height <= 0) return;

    const relX = Math.max(0, Math.min(100, ((e.clientX - rect.left) / rect.width) * 100));
    const relY = Math.max(0, Math.min(100, ((e.clientY - rect.top) / rect.height) * 100));

    card.style.setProperty('--sheen-x', `${relX.toFixed(1)}%`);
    card.style.setProperty('--sheen-y', `${relY.toFixed(1)}%`);
    card.classList.remove('touch-sheen-active');
    // Force a single reflow so rapid consecutive taps re-trigger the optical pulse
    void card.offsetWidth;
    card.classList.add('touch-sheen-active');

    const prevTimer = timers.get(card);
    if (prevTimer) window.clearTimeout(prevTimer);
    const nextTimer = window.setTimeout(() => {
      card.classList.remove('touch-sheen-active');
    }, 520);
    timers.set(card, nextTimer);
  };

  document.addEventListener('pointerdown', onPointerDown, { passive: true });
  return () => {
    document.removeEventListener('pointerdown', onPointerDown);
  };
}

/**
 * Generates a calm, neutral WhatsApp summary of the current 50/50 monthly balance.
 */
export function buildWhatsAppBalanceSummary(
  expenses: Expense[],
  partialPaidMxn: number
): string {
  const balance = computeAdjustedBalance(expenses, partialPaidMxn, 'todos');
  const pending = expenses.filter((e) => e.status === 'pendiente');
  const directionLine =
    balance.netForMama > 0
      ? `Saldo 50/50 pendiente: ${formatMxn(balance.netForMama)} (Carlos transfiere a Mariana).`
      : balance.netForMama < 0
        ? `Saldo 50/50 pendiente: ${formatMxn(Math.abs(balance.netForMama))} (Mariana transfiere a Carlos).`
        : 'Saldo 50/50 al corriente ($0 MXN pendientes).';

  const pendingLines = pending
    .slice(0, 5)
    .map(
      (e) =>
        `• ${e.concept} (${formatMxn(e.amountMxn)} · pagó ${e.paidBy === 'mama' ? 'Mariana' : 'Carlos'})`
    );

  const lines = [
    'Hola Carlos, te comparto el resumen actualizado de gastos 50/50 de noviembre (Sofía y Mateo):',
    '',
    `• Pagado por Mariana: ${formatMxn(balance.mamaPaid)}`,
    `• Pagado por Carlos: ${formatMxn(balance.papaPaid)}`,
    balance.partialAppliedMxn > 0
      ? `• Abono parcial confirmado: ${formatMxn(balance.partialAppliedMxn)}`
      : null,
    directionLine,
    pendingLines.length > 0 ? '' : null,
    pendingLines.length > 0 ? 'Gastos pendientes incluidos:' : null,
    ...pendingLines,
    '',
    'Cuando tengas un momento lo revisamos con calma en la app. ¡Gracias!',
  ].filter((l): l is string => l !== null);

  return lines.join('\n');
}

/**
 * Generates a calm, neutral WhatsApp summary of the upcoming week's custody schedule.
 */
export function buildWhatsAppWeekSummary(): string {
  const upcoming = CUSTODY_EXCHANGES.filter((ex) => ex.day >= 22).slice(0, 3);
  const exchangeLines = upcoming.map(
    (ex) =>
      `• ${ex.dateLabel} · ${ex.time}\n  ${ex.summary} (${ex.location})\n  Llevar: ${ex.itemsToBring.join(', ')}`
  );

  return [
    'Hola Carlos, te comparto el calendario de entregas de Sofía y Mateo para esta semana:',
    '',
    '• Hoy dom 22 nov: Con Mamá (Mariana)',
    '• Lun 23 a mié 25 nov: Con Papá (Carlos)',
    '• Jue 26 a dom 29 nov: Con Mamá (Mariana)',
    '',
    'Próximos intercambios acordados:',
    ...exchangeLines,
    '',
    'Avísame si necesitas ajustar algún horario o punto de entrega. ¡Saludos!',
  ].join('\n');
}

export function buildWhatsAppUrl(message: string): string {
  return `https://wa.me/?text=${encodeURIComponent(message)}`;
}
