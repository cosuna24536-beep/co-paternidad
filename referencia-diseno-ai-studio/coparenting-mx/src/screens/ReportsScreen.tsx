import { Check, Share2, X } from 'lucide-react';
import { AnimatePresence, motion } from 'motion/react';
import { useState } from 'react';
import {
  AnimatedBar,
  AnimatedCount,
  CountUpMxn,
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  SPRING_TACTILE,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import type { AppTheme } from '../components/SettingsSheet';
import {
  NOVEMBER_2026_CUSTODY,
  formatMxn,
} from '../data/mockData';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type { Expense, ExpenseCategory } from '../types';
import {
  computeAdjustedBalance,
  computeMonthlyProgress,
  computeWeeklyVsMonthlyAnalytics,
} from '../utils/financialHealth';

interface ReportsScreenProps {
  expenses: Expense[];
  partialPaidMxn?: number;
  theme: AppTheme;
  onBack: () => void;
}

const LIGHT_CATEGORY_COLORS: Record<ExpenseCategory, string> = {
  Colegiatura: '#1E3A8A',
  Doctor: '#FF6B4A',
  Ropa: '#F59E0B',
  Actividades: '#3B6FD8',
  Útiles: '#EA8C55',
  Otros: '#8A9BB0',
};

const DARK_CATEGORY_COLORS: Record<ExpenseCategory, string> = {
  Colegiatura: '#60A5FA',
  Doctor: '#FF6B4A',
  Ropa: '#F59E0B',
  Actividades: '#7DD3FC',
  Útiles: '#FB923C',
  Otros: '#94A3B8',
};

async function copyTextToClipboard(text: string): Promise<boolean> {
  if (typeof navigator !== 'undefined' && navigator.clipboard?.writeText) {
    try {
      await navigator.clipboard.writeText(text);
      return true;
    } catch {
      // Fallback when Clipboard API is restricted (e.g. iframe context)
    }
  }
  try {
    const textarea = document.createElement('textarea');
    textarea.value = text;
    textarea.setAttribute('readonly', '');
    textarea.style.position = 'fixed';
    textarea.style.opacity = '0';
    textarea.style.pointerEvents = 'none';
    document.body.appendChild(textarea);
    textarea.select();
    const ok = document.execCommand('copy');
    document.body.removeChild(textarea);
    return ok;
  } catch {
    return false;
  }
}

export function ReportsScreen({
  expenses,
  partialPaidMxn = 0,
  theme,
  onBack,
}: ReportsScreenProps) {
  const reduced = usePrefersReducedMotion();
  const [copiedText, setCopiedText] = useState<string | null>(null);
  const [focusedCategory, setFocusedCategory] = useState<ExpenseCategory | null>(null);
  const isDark = theme === 'dark';
  const categoryColors = isDark ? DARK_CATEGORY_COLORS : LIGHT_CATEGORY_COLORS;

  const activeExpenses = expenses.filter((e) => e.status !== 'rechazado');
  const totalSpent = activeExpenses.reduce((sum, e) => sum + e.amountMxn, 0);
  const balance = computeAdjustedBalance(expenses, partialPaidMxn, 'todos');
  const weeklyAnalytics = computeWeeklyVsMonthlyAnalytics(expenses);
  const monthlyProgress = computeMonthlyProgress(expenses, partialPaidMxn);
  const maxWeekAmount = Math.max(
    1,
    weeklyAnalytics.weeklyAverage,
    ...weeklyAnalytics.weeks.map((w) => w.amountMxn)
  );
  const avgLineBottomPct = Math.min(
    92,
    Math.max(12, Math.round((weeklyAnalytics.weeklyAverage / maxWeekAmount) * 100))
  );

  // Progress ring geometry (calm warm ring, no glassmorphism)
  const progressRingRadius = 38;
  const progressRingCircumference = 2 * Math.PI * progressRingRadius;
  const progressRingOffset =
    progressRingCircumference * (1 - monthlyProgress.custodyElapsedPct / 100);

  // Group by category
  const categoryTotalsMap = new Map<ExpenseCategory, number>();
  for (const exp of activeExpenses) {
    categoryTotalsMap.set(
      exp.category,
      (categoryTotalsMap.get(exp.category) ?? 0) + exp.amountMxn
    );
  }
  const categoryBreakdown = Array.from(categoryTotalsMap.entries())
    .map(([category, amount]) => ({
      category,
      amount,
      pct: totalSpent > 0 ? Math.round((amount / totalSpent) * 100) : 0,
      color: categoryColors[category] ?? (isDark ? '#60A5FA' : '#1E3A8A'),
    }))
    .sort((a, b) => b.amount - a.amount);

  const focusedItem = focusedCategory
    ? categoryBreakdown.find((c) => c.category === focusedCategory) ?? null
    : null;

  // Build SVG donut chart segments with exact rotation + strokeDashoffset growth
  const radius = 56;
  const circumference = 2 * Math.PI * radius;
  let runningFraction = 0;
  const donutSegments = categoryBreakdown.map((item) => {
    const fraction = totalSpent > 0 ? item.amount / totalSpent : 0;
    const strokeLength = fraction * circumference;
    const startDeg = runningFraction * 360;
    const targetDashoffset = circumference - strokeLength;
    runningFraction += fraction;
    return {
      ...item,
      startDeg,
      targetDashoffset,
    };
  });

  // Custody days for November 2026
  const mamaDays = Object.values(NOVEMBER_2026_CUSTODY).filter((p) => p === 'mama').length;
  const papaDays = Object.values(NOVEMBER_2026_CUSTODY).filter((p) => p === 'papa').length;
  const totalDays = mamaDays + papaDays;
  const mamaPct = Math.round((mamaDays / totalDays) * 100);
  const papaPct = 100 - mamaPct;

  const sofiaSpent = activeExpenses
    .filter((e) => e.child === 'sofia')
    .reduce((s, e) => s + e.amountMxn, 0);
  const mateoSpent = activeExpenses
    .filter((e) => e.child === 'mateo')
    .reduce((s, e) => s + e.amountMxn, 0);

  const summaryText = `Resumen mensual CoParenting MX (Noviembre 2026): gasto total ${formatMxn(totalSpent)}, saldo ${formatMxn(balance.netForMama)}, custodia ${mamaDays} días mamá / ${papaDays} días papá.`;

  const handleShareSummary = async () => {
    await copyTextToClipboard(summaryText);
    setCopiedText(summaryText);
  };

  return (
    <div className="pb-[220px]">
      <ScreenHeader
        title="Reportes mensuales"
        subtitle="Noviembre 2026 · Gastos y custodia"
        onBack={onBack}
        scrollLinked
      />

      <div className="px-4 pt-4 space-y-6">
        {/* Top Summary KPI Strip — individually staggered hero cards */}
        <div className="grid grid-cols-2 gap-4">
          <StaggerItem index={0} tier="hero">
            <div className="ui-card h-full">
              <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                Gasto total nov.
              </div>
              <div className="type-section text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums break-words mt-2">
                <CountUpMxn value={totalSpent} />
              </div>
              <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] mt-1 tabular-nums">
                <AnimatedCount value={activeExpenses.length} durationMs={480} /> conceptos registrados
              </div>
            </div>
          </StaggerItem>
          <StaggerItem index={1} stepSec={0.07} tier="hero">
            <div className="ui-card h-full">
              <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                Saldo pendiente
              </div>
              <div
                className={`type-section tabular-nums break-words mt-2 ${
                  balance.netForMama !== 0
                    ? 'text-[#B83B1F] dark:text-[#FFA28B]'
                    : 'text-[#1E3A8A] dark:text-[#93C5FD]'
                }`}
              >
                <CountUpMxn value={balance.netForMama} />
              </div>
              <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] mt-1">
                {balance.netForMama > 0
                  ? 'Por recibir'
                  : balance.netForMama < 0
                    ? 'Por pagar'
                    : 'Al corriente'}
              </div>
            </div>
          </StaggerItem>
        </div>

        {/* Share Monthly Summary Button — Single Primary Action */}
        <StaggerItem index={1} tier="primary">
          <div className="space-y-4">
            <button
              type="button"
              onClick={handleShareSummary}
              className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} w-full type-body`}
            >
              <motion.span
                key={copiedText ? 'copied' : 'share'}
                initial={reduced ? false : { scale: 0.72, rotate: -10 }}
                animate={{ scale: 1, rotate: 0 }}
                transition={reduced ? { duration: 0 } : SPRING_TACTILE}
                className="inline-flex"
              >
                {copiedText ? (
                  <Check className="w-4 h-4 shrink-0" strokeWidth={2.8} />
                ) : (
                  <Share2 className="w-4 h-4 shrink-0" />
                )}
              </motion.span>
              <span>Compartir resumen</span>
            </button>

            <AnimatePresence>
              {copiedText && (
                <motion.div
                  key="summary-copied-box"
                  role="status"
                  aria-live="polite"
                  initial={reduced ? false : { opacity: 0, y: -6, scale: 0.98 }}
                  animate={{ opacity: 1, y: 0, scale: 1 }}
                  exit={reduced ? { opacity: 0 } : { opacity: 0, y: -4, scale: 0.99 }}
                  transition={{ duration: reduced ? 0 : 0.22, ease: EASE_EMPHATIC }}
                  className="ui-card space-y-2"
                >
                  <div className="flex items-center justify-between gap-2">
                    <div className="flex items-center gap-2 min-w-0">
                      <span className="w-7 h-7 rounded-full bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
                        <Check className="w-4 h-4" strokeWidth={3} />
                      </span>
                      <span className="type-card text-[#1E3A8A] dark:text-[#93C5FD]">
                        Resumen copiado
                      </span>
                    </div>
                    <button
                      type="button"
                      onClick={() => setCopiedText(null)}
                      aria-label="Ocultar confirmación de resumen copiado"
                      className="press-spring min-w-[48px] min-h-[48px] -mr-2 -my-2 rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 cursor-pointer shrink-0"
                    >
                      <X className="w-4 h-4" />
                    </button>
                  </div>
                  <p className="ui-surface-muted p-4 type-body-sm text-[#1F2933] dark:text-[#F4F1EA] break-words select-all">
                    {copiedText}
                  </p>
                </motion.div>
              )}
            </AnimatePresence>
          </div>
        </StaggerItem>

        {/* Visualización de progreso mensual (única ubicación, sin duplicar en otras pantallas) */}
        <StaggerItem index={2} tier="primary">
          <section aria-label="Avance del mes" className="ui-card space-y-4">
            <div className="flex items-center justify-between gap-4">
              <div className="min-w-0 space-y-1">
                <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  Avance de noviembre
                </div>
                <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                  Mes de custodia cumplido
                </h2>
                <p className="type-body-sm text-[#465363] dark:text-[#C8D6E8]">
                  Van{' '}
                  <strong className="text-[#1F2933] dark:text-[#F4F1EA] tabular-nums">
                    {monthlyProgress.custodyElapsedDays} de {monthlyProgress.custodyTotalDays} días
                  </strong>{' '}
                  ({monthlyProgress.mamaElapsedDays} con Mamá · {monthlyProgress.papaElapsedDays}{' '}
                  con Papá). Restan {monthlyProgress.custodyRemainingDays} días del mes.
                </p>
              </div>

              {/* Calm circular progress ring — warm forest palette, no glassmorphism */}
              <div
                className="relative w-24 h-24 shrink-0"
                role="img"
                aria-label={`${monthlyProgress.custodyElapsedPct}% del mes de custodia cumplido`}
              >
                <svg viewBox="0 0 92 92" className="w-full h-full -rotate-90">
                  <circle
                    cx="46"
                    cy="46"
                    r={progressRingRadius}
                    fill="none"
                    strokeWidth="8"
                    className="stroke-[#EFE6D8] dark:stroke-[#1C3257]"
                  />
                  <motion.circle
                    cx="46"
                    cy="46"
                    r={progressRingRadius}
                    fill="none"
                    strokeWidth="8"
                    strokeLinecap="round"
                    strokeDasharray={progressRingCircumference}
                    initial={reduced ? false : { strokeDashoffset: progressRingCircumference }}
                    animate={{ strokeDashoffset: progressRingOffset }}
                    transition={{ duration: reduced ? 0 : 0.78, ease: EASE_EMPHATIC }}
                    className="stroke-[#1E3A8A] dark:stroke-[#60A5FA]"
                  />
                </svg>
                <div className="absolute inset-0 flex flex-col items-center justify-center text-center leading-none">
                  <span className="type-section text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums">
                    <AnimatedCount
                      value={monthlyProgress.custodyElapsedPct}
                      durationMs={640}
                      suffix="%"
                    />
                  </span>
                  <span className="text-[11px] font-semibold text-[#4E5B6B] dark:text-[#9DB3CE] mt-0.5">
                    del mes
                  </span>
                </div>
              </div>
            </div>

            {/* Supporting bar: % de gastos 50/50 cubiertos */}
            <div className="pt-3 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 space-y-2">
              <div className="flex items-baseline justify-between gap-2 flex-wrap">
                <span className="type-label text-[#1F2933] dark:text-[#F4F1EA]">
                  Gastos 50/50 cubiertos
                </span>
                <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums">
                  <AnimatedCount
                    value={monthlyProgress.expensesCoveredPct}
                    durationMs={580}
                    suffix="%"
                  />{' '}
                  · {formatMxn(monthlyProgress.expensesCoveredMxn)} de{' '}
                  {formatMxn(monthlyProgress.expensesActiveTotalMxn)}
                </span>
              </div>
              <AnimatedBar
                fraction={monthlyProgress.expensesCoveredPct / 100}
                delay={0.14}
                heightClassName="h-2"
                ariaLabel={`Gastos 50/50 cubiertos: ${monthlyProgress.expensesCoveredPct}%`}
              />
              <p className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                {monthlyProgress.settledExpensesCount} de {monthlyProgress.activeExpensesCount}{' '}
                movimientos liquidados
                {partialPaidMxn > 0 ? ` · incluye abono parcial de ${formatMxn(partialPaidMxn)}` : ''}
              </p>
            </div>
          </section>
        </StaggerItem>

        {/* Zenvest Analytics: Gasto semanal vs gasto mensual (visible sin filtros) */}
        <StaggerItem index={3} tier="primary" revealOnScroll>
          <section className="ui-card space-y-4">
            <div className="space-y-1">
              <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Gasto semanal frente al mensual
              </h2>
              <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF]">
                Comparativa por semana dentro del total de noviembre
              </p>
            </div>

            {/* Monthly total vs Weekly average summary */}
            <div className="grid grid-cols-2 gap-3">
              <div className="ui-surface-muted p-3.5">
                <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  Total del mes
                </div>
                <div className="type-card font-bold text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums mt-1">
                  <CountUpMxn value={weeklyAnalytics.monthlyTotal} />
                </div>
                <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums mt-1">
                  Liquidado: {formatMxn(weeklyAnalytics.settledTotal)}
                </div>
              </div>
              <div className="ui-surface-muted p-3.5">
                <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  Promedio semanal
                </div>
                <div className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  <CountUpMxn value={weeklyAnalytics.weeklyAverage} />
                </div>
                <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums mt-1">
                  Pendiente: {formatMxn(weeklyAnalytics.pendingTotal)}
                </div>
              </div>
            </div>

            {/* 4-week vertical bars with weekly-average dashed reference */}
            <div className="pt-2 space-y-2">
              <div className="flex items-center justify-between gap-2 type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                <span>Distribución por semana</span>
                <span className="tabular-nums">
                  Línea guía: {formatMxn(weeklyAnalytics.weeklyAverage)}/sem
                </span>
              </div>

              <div className="relative pt-6 pb-1 px-1">
                {/* Dashed monthly-average reference line */}
                <div
                  aria-hidden="true"
                  style={{ bottom: `${avgLineBottomPct}%` }}
                  className="pointer-events-none absolute left-0 right-0 border-t border-dashed border-[#D97706]/55 dark:border-[#F59E0B]/60 z-10"
                />

                <div className="grid grid-cols-4 gap-2 items-end h-36">
                  {weeklyAnalytics.weeks.map((week, idx) => {
                    const heightPct =
                      week.amountMxn > 0
                        ? Math.max(10, Math.round((week.amountMxn / maxWeekAmount) * 100))
                        : 4;
                    const isPeak =
                      week.amountMxn > 0 && week.id === weeklyAnalytics.highestWeek.id;
                    return (
                      <div
                        key={week.id}
                        className="h-full flex flex-col items-center justify-end gap-1.5"
                      >
                        <span className="text-[11px] font-semibold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums leading-none">
                          {week.amountMxn > 0
                            ? `$${Math.round(week.amountMxn).toLocaleString('es-MX')}`
                            : '$0'}
                        </span>
                        <div className="w-full h-24 rounded-xl bg-[#F5EDE2] dark:bg-[#192C4D] flex items-end overflow-hidden p-1">
                          <motion.div
                            initial={reduced ? false : { scaleY: 0 }}
                            animate={{ scaleY: 1 }}
                            transition={{
                              duration: reduced ? 0 : 0.62,
                              delay: reduced ? 0 : 0.08 + idx * 0.07,
                              ease: EASE_EMPHATIC,
                            }}
                            style={{
                              height: `${heightPct}%`,
                              transformOrigin: 'bottom center',
                            }}
                            className={`w-full rounded-lg ${
                              week.amountMxn === 0
                                ? 'bg-[#1E3A8A]/15 dark:bg-[#93C5FD]/15'
                                : isPeak
                                  ? 'bg-[#1E3A8A] dark:bg-[#60A5FA]'
                                  : 'bg-[#3B6FD8] dark:bg-[#60A5FA]'
                            }`}
                          />
                        </div>
                      </div>
                    );
                  })}
                </div>
              </div>

              <div className="grid grid-cols-4 gap-2 text-center">
                {weeklyAnalytics.weeks.map((week) => (
                  <div key={`${week.id}-label`} className="space-y-0.5">
                    <div className="type-label text-[#1F2933] dark:text-[#F4F1EA]">
                      {week.label}
                    </div>
                    <div className="text-[11px] text-[#4E5B6B] dark:text-[#9DB3CE] leading-tight">
                      {week.rangeLabel}
                    </div>
                    <div className="text-[11px] font-semibold text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums">
                      {week.pctOfMonth}%
                    </div>
                  </div>
                ))}
              </div>
            </div>

            {/* Contribution summary across the month */}
            <div className="pt-3 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 flex items-center justify-between gap-2 flex-wrap type-body-sm text-[#465363] dark:text-[#C8D6E8]">
              <span className="tabular-nums">
                Mariana: <strong className="text-[#1E3A8A] dark:text-[#93C5FD]">{formatMxn(weeklyAnalytics.mamaTotal)}</strong> ({weeklyAnalytics.mamaPct}%)
              </span>
              <span className="tabular-nums">
                Carlos: <strong className="text-[#1F2933] dark:text-[#F4F1EA]">{formatMxn(weeklyAnalytics.papaTotal)}</strong> ({weeklyAnalytics.papaPct}%)
              </span>
            </div>
          </section>
        </StaggerItem>

        {/* Chart 1: Gastos por categoría (animated SVG donut + interactive legend) */}
        <StaggerItem index={3} tier="primary" revealOnScroll>
          <section className="ui-card space-y-4">
            <div>
              <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Gastos por categoría
              </h2>
              <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                Distribución de gastos en noviembre 2026
              </p>
            </div>

            <div className="flex items-center justify-center py-2">
              <div className="relative w-40 h-40">
                <svg
                  viewBox="0 0 150 150"
                  className="w-full h-full -rotate-90 overflow-visible"
                  role="img"
                  aria-label="Gráfica de gastos por categoría"
                >
                  <circle
                    cx="75"
                    cy="75"
                    r={radius}
                    fill="none"
                    stroke={isDark ? '#1F3963' : '#F5EAE0'}
                    strokeWidth="22"
                  />
                  {donutSegments.map((seg, idx) => {
                    const isSelected = focusedCategory === seg.category;
                    const isDimmed = focusedCategory !== null && !isSelected;
                    return (
                      <g key={seg.category} transform={`rotate(${seg.startDeg} 75 75)`}>
                        <motion.circle
                          cx="75"
                          cy="75"
                          r={radius}
                          fill="none"
                          stroke={seg.color}
                          strokeDasharray={circumference}
                          initial={
                            reduced
                              ? false
                              : { strokeDashoffset: circumference, strokeWidth: 22, opacity: 1 }
                          }
                          animate={{
                            strokeDashoffset: seg.targetDashoffset,
                            strokeWidth: isSelected ? 26 : 22,
                            opacity: isDimmed ? 0.34 : 1,
                          }}
                          transition={{
                            strokeDashoffset: {
                              duration: reduced ? 0 : 0.82,
                              delay: reduced ? 0 : idx * 0.06,
                              ease: EASE_EMPHATIC,
                            },
                            strokeWidth: reduced ? { duration: 0 } : SPRING_TACTILE,
                            opacity: { duration: reduced ? 0 : 0.2 },
                          }}
                        />
                      </g>
                    );
                  })}
                </svg>
                <div className="absolute inset-0 flex flex-col items-center justify-center text-center px-3 pointer-events-none">
                  <span className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                    {focusedItem ? focusedItem.category : 'Total'}
                  </span>
                  <span className="type-card font-bold text-[#1E3A8A] dark:text-[#F4F1EA] tabular-nums">
                    <CountUpMxn
                      value={focusedItem ? focusedItem.amount : totalSpent}
                      suffix=""
                      durationMs={520}
                    />
                  </span>
                  <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                    {focusedItem ? `${focusedItem.pct}%` : 'MXN'}
                  </span>
                </div>
              </div>
            </div>

            <div className="space-y-2">
              {categoryBreakdown.map((item, idx) => {
                const isSelected = focusedCategory === item.category;
                return (
                  <motion.button
                    key={item.category}
                    type="button"
                    aria-pressed={isSelected}
                    onClick={() =>
                      setFocusedCategory((prev) =>
                        prev === item.category ? null : item.category
                      )
                    }
                    initial={reduced ? false : { opacity: 0, y: 8 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{
                      duration: reduced ? 0 : 0.28,
                      delay: reduced ? 0 : 0.14 + idx * 0.065,
                      ease: EASE_OUT_SOFT,
                    }}
                    className={`press-spring w-full text-left p-2.5 -mx-0 rounded-xl space-y-1.5 transition-colors cursor-pointer ${
                      isSelected
                        ? 'bg-[#F7F1E8] dark:bg-[#192C4D] ring-1 ring-[#1E3A8A]/20 dark:ring-[#93C5FD]/25 shadow-[0_2px_8px_rgba(30,58,138,0.08)]'
                        : 'hover:bg-[#F7F1E8]/60 dark:hover:bg-[#192C4D]/50 hover:shadow-[0_3px_10px_rgba(30,58,138,0.07)] dark:hover:shadow-[0_3px_12px_rgba(0,0,0,0.3)] active:shadow-none'
                    }`}
                  >
                    <div className="flex items-center justify-between type-body-sm gap-2">
                      <div className="flex items-center gap-2 font-semibold text-[#1F2933] dark:text-[#F4F1EA]">
                        <span
                          className="w-3 h-3 rounded-full shrink-0"
                          style={{ backgroundColor: item.color }}
                        />
                        <span>{item.category}</span>
                      </div>
                      <div className="font-semibold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums text-right">
                        {formatMxn(item.amount)}{' '}
                        <span className="text-[#4E5B6B] dark:text-[#9DB3CE] font-normal">
                          ({item.pct}%)
                        </span>
                      </div>
                    </div>
                    <AnimatedBar
                      fraction={item.pct / 100}
                      delay={0.18 + idx * 0.065}
                      colorClassName=""
                      trackClassName="bg-[#F0E7DB] dark:bg-[#111E36]"
                      barStyle={{ backgroundColor: item.color }}
                    />
                  </motion.button>
                );
              })}
            </div>
          </section>
        </StaggerItem>

        {/* Chart 2: Días de custodia por progenitor (GPU scaleX comparison bars) */}
        <StaggerItem index={3} tier="secondary" revealOnScroll>
          <section className="ui-card space-y-4">
            <div>
              <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Días de custodia por progenitor
              </h2>
              <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                Noviembre 2026 (30 días en total)
              </p>
            </div>

            {/* Stacked visual bar growing smoothly via GPU transform: scaleX */}
            <div className="h-10 rounded-xl overflow-hidden flex bg-[#F7F1E8] dark:bg-[#192C4D]">
              <div
                style={{ width: `${mamaPct}%` }}
                className="relative h-full overflow-hidden flex items-center justify-center"
              >
                <motion.div
                  aria-hidden="true"
                  initial={reduced ? false : { scaleX: 0 }}
                  animate={{ scaleX: 1 }}
                  transition={{
                    duration: reduced ? 0 : 0.72,
                    delay: reduced ? 0 : 0.12,
                    ease: EASE_EMPHATIC,
                  }}
                  style={{ transformOrigin: 'left center' }}
                  className="absolute inset-0 bg-[#1E3A8A] dark:bg-[#1D4ED8]"
                />
                <span className="relative z-10 text-white type-label tabular-nums whitespace-nowrap">
                  <AnimatedCount value={mamaDays} durationMs={640} /> días
                </span>
              </div>
              <div
                style={{ width: `${papaPct}%` }}
                className="relative h-full overflow-hidden flex items-center justify-center"
              >
                <motion.div
                  aria-hidden="true"
                  initial={reduced ? false : { scaleX: 0 }}
                  animate={{ scaleX: 1 }}
                  transition={{
                    duration: reduced ? 0 : 0.72,
                    delay: reduced ? 0 : 0.22,
                    ease: EASE_EMPHATIC,
                  }}
                  style={{ transformOrigin: 'right center' }}
                  className="absolute inset-0 bg-[#B83B1F] dark:bg-[#C44324]"
                />
                <span className="relative z-10 text-white type-label tabular-nums whitespace-nowrap">
                  <AnimatedCount value={papaDays} durationMs={640} /> días
                </span>
              </div>
            </div>

            <div className="grid grid-cols-2 gap-4">
              <div className="ui-surface-muted p-4">
                <div className="type-label text-[#1E3A8A] dark:text-[#A5CEFE] flex items-center gap-1.5">
                  <span
                    aria-hidden="true"
                    className="w-2.5 h-2.5 rounded-full bg-[#1E3A8A] dark:bg-[#60A5FA] shrink-0"
                  />
                  <span>Mamá (Mariana)</span>
                </div>
                <div className="type-section text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums mt-2">
                  <AnimatedCount value={mamaDays} durationMs={640} /> días
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#C8D6E8] tabular-nums mt-1">
                  <AnimatedCount value={mamaPct} durationMs={640} suffix="%" /> del mes
                </div>
              </div>
              <div className="ui-surface-muted p-4">
                <div className="type-label text-[#9E2F16] dark:text-[#FFB09B] flex items-center gap-1.5">
                  <span
                    aria-hidden="true"
                    className="w-2.5 h-2.5 rounded-full bg-[#FF6B4A] shrink-0"
                  />
                  <span>Papá (Carlos)</span>
                </div>
                <div className="type-section text-[#9E2F16] dark:text-[#FFB09B] tabular-nums mt-2">
                  <AnimatedCount value={papaDays} durationMs={640} /> días
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#C8D6E8] tabular-nums mt-1">
                  <AnimatedCount value={papaPct} durationMs={640} suffix="%" /> del mes
                </div>
              </div>
            </div>
          </section>
        </StaggerItem>

        {/* Gasto por hijo */}
        <StaggerItem index={4} tier="subtle" revealOnScroll>
          <section className="ui-card space-y-4">
            <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
              Gastos registrados por hijo
            </h2>
            <div className="grid grid-cols-2 gap-4">
              <div className="ui-surface-muted p-4">
                <div className="type-body-sm font-medium text-[#465363] dark:text-[#B8C9DF]">
                  Sofía (9 años)
                </div>
                <div className="type-section text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  <CountUpMxn value={sofiaSpent} />
                </div>
              </div>
              <div className="ui-surface-muted p-4">
                <div className="type-body-sm font-medium text-[#465363] dark:text-[#B8C9DF]">
                  Mateo (6 años)
                </div>
                <div className="type-section text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  <CountUpMxn value={mateoSpent} />
                </div>
              </div>
            </div>
          </section>
        </StaggerItem>
      </div>
    </div>
  );
}

