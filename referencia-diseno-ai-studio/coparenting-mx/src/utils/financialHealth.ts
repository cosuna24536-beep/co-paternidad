import {
  FAMILY_INFO,
  NOVEMBER_2026_CUSTODY,
  computeBalance,
  formatMxn,
} from '../data/mockData';
import type { ChildFilter, Expense } from '../types';

export interface FinancialHealthFactor {
  id: string;
  label: string;
  detail: string;
  score: number;
  maxScore: number;
}

export interface FamilyFinancialHealth {
  score: number;
  statusLabel: string;
  summary: string;
  factors: FinancialHealthFactor[];
  totalSpent: number;
  mamaTotal: number;
  papaTotal: number;
  mamaPct: number;
  papaPct: number;
  settledCount: number;
  pendingCount: number;
  rejectedCount: number;
  receiptCount: number;
  netForMama: number;
  weeklyAverage: number;
}

export interface WeeklySpendBucket {
  id: string;
  label: string;
  rangeLabel: string;
  amountMxn: number;
  count: number;
  pctOfMonth: number;
}

export interface WeeklyMonthlyAnalytics {
  monthlyTotal: number;
  weeklyAverage: number;
  activeWeeksCount: number;
  highestWeek: WeeklySpendBucket;
  settledTotal: number;
  pendingTotal: number;
  mamaTotal: number;
  papaTotal: number;
  mamaPct: number;
  papaPct: number;
  weeks: WeeklySpendBucket[];
}

export interface AdjustedBalanceResult {
  mamaPaid: number;
  papaPaid: number;
  totalPending: number;
  rawNetForMama: number;
  partialAppliedMxn: number;
  netForMama: number;
  pendingCount: number;
  sofiaNetForMama: number;
  mateoNetForMama: number;
}

export interface MonthlyProgressSummary {
  custodyElapsedDays: number;
  custodyTotalDays: number;
  custodyRemainingDays: number;
  custodyElapsedPct: number;
  mamaElapsedDays: number;
  papaElapsedDays: number;
  expensesCoveredMxn: number;
  expensesActiveTotalMxn: number;
  expensesCoveredPct: number;
  settledExpensesCount: number;
  activeExpensesCount: number;
}

function extractDayOfMonth(dateLabel: string): number {
  const match = dateLabel.match(/\b(\d{1,2})\b/);
  if (!match) return 22;
  const parsed = Number.parseInt(match[1], 10);
  if (!Number.isFinite(parsed) || parsed < 1 || parsed > 31) return 22;
  return parsed;
}

/**
 * Computes coherent balance across all screens including any active partial payment,
 * guaranteeing that Sofía + Mateo always equals the exact total net balance.
 */
export function computeAdjustedBalance(
  expenses: Expense[],
  partialPaidMxn = 0,
  filter: ChildFilter = 'todos'
): AdjustedBalanceResult {
  const allBal = computeBalance(expenses, 'todos');
  const sofiaRaw = computeBalance(expenses, 'sofia');
  const mateoRaw = computeBalance(expenses, 'mateo');

  const safePartial = Math.max(0, Math.min(Math.abs(allBal.netForMama), Math.round(partialPaidMxn)));
  const sign = allBal.netForMama >= 0 ? 1 : -1;
  const remainingTotalNet =
    allBal.netForMama === 0 ? 0 : sign * Math.max(0, Math.abs(allBal.netForMama) - safePartial);

  let sofiaNet = sofiaRaw.netForMama;
  let mateoNet = mateoRaw.netForMama;

  if (safePartial > 0 && Math.abs(allBal.netForMama) > 0) {
    const ratio = Math.abs(remainingTotalNet) / Math.abs(allBal.netForMama);
    sofiaNet = Math.round(sofiaRaw.netForMama * ratio);
    // Derive Mateo from exact difference so Sofía + Mateo === remainingTotalNet with zero rounding drift
    mateoNet = remainingTotalNet - sofiaNet;
  }

  if (filter === 'sofia') {
    return {
      mamaPaid: sofiaRaw.mamaPaid,
      papaPaid: sofiaRaw.papaPaid,
      totalPending: sofiaRaw.totalPending,
      rawNetForMama: sofiaRaw.netForMama,
      partialAppliedMxn: Math.abs(sofiaRaw.netForMama - sofiaNet),
      netForMama: sofiaNet,
      pendingCount: sofiaRaw.pendingCount,
      sofiaNetForMama: sofiaNet,
      mateoNetForMama: mateoNet,
    };
  }

  if (filter === 'mateo') {
    return {
      mamaPaid: mateoRaw.mamaPaid,
      papaPaid: mateoRaw.papaPaid,
      totalPending: mateoRaw.totalPending,
      rawNetForMama: mateoRaw.netForMama,
      partialAppliedMxn: Math.abs(mateoRaw.netForMama - mateoNet),
      netForMama: mateoNet,
      pendingCount: mateoRaw.pendingCount,
      sofiaNetForMama: sofiaNet,
      mateoNetForMama: mateoNet,
    };
  }

  return {
    mamaPaid: allBal.mamaPaid,
    papaPaid: allBal.papaPaid,
    totalPending: allBal.totalPending,
    rawNetForMama: allBal.netForMama,
    partialAppliedMxn: safePartial,
    netForMama: remainingTotalNet,
    pendingCount: allBal.pendingCount,
    sofiaNetForMama: sofiaNet,
    mateoNetForMama: mateoNet,
  };
}

/**
 * Computes monthly custody elapsed % and 50/50 expenses covered % strictly from existing data.
 * Rendered once in ReportsScreen (never duplicated across screens).
 */
export function computeMonthlyProgress(
  expenses: Expense[],
  partialPaidMxn = 0
): MonthlyProgressSummary {
  const custodyDaysEntries = Object.entries(NOVEMBER_2026_CUSTODY);
  const custodyTotalDays = custodyDaysEntries.length; // 30 days in Nov 2026
  const today = FAMILY_INFO.todayDayNumber; // 22 nov
  const custodyElapsedDays = Math.min(custodyTotalDays, today);
  const custodyRemainingDays = Math.max(0, custodyTotalDays - custodyElapsedDays);
  const custodyElapsedPct =
    custodyTotalDays > 0 ? Math.round((custodyElapsedDays / custodyTotalDays) * 100) : 0;

  let mamaElapsedDays = 0;
  let papaElapsedDays = 0;
  for (const [dayStr, parent] of custodyDaysEntries) {
    const day = Number.parseInt(dayStr, 10);
    if (day <= custodyElapsedDays) {
      if (parent === 'mama') mamaElapsedDays += 1;
      else papaElapsedDays += 1;
    }
  }

  const activeExpenses = expenses.filter((e) => e.status !== 'rechazado');
  const settledExpenses = activeExpenses.filter((e) => e.status === 'liquidado');
  const expensesActiveTotalMxn = activeExpenses.reduce((sum, e) => sum + e.amountMxn, 0);
  const settledMxn = settledExpenses.reduce((sum, e) => sum + e.amountMxn, 0);

  // If a partial payment has been applied toward pending 50/50 balance, credit its 2x shared coverage calmly
  const bal = computeBalance(expenses, 'todos');
  const safePartial = Math.max(0, Math.min(Math.abs(bal.netForMama), Math.round(partialPaidMxn)));
  const partialCoverageMxn =
    Math.abs(bal.netForMama) > 0
      ? Math.round((safePartial / Math.abs(bal.netForMama)) * bal.totalPending)
      : 0;
  const expensesCoveredMxn = Math.min(expensesActiveTotalMxn, settledMxn + partialCoverageMxn);
  const expensesCoveredPct =
    expensesActiveTotalMxn > 0
      ? Math.round((expensesCoveredMxn / expensesActiveTotalMxn) * 100)
      : 100;

  return {
    custodyElapsedDays,
    custodyTotalDays,
    custodyRemainingDays,
    custodyElapsedPct,
    mamaElapsedDays,
    papaElapsedDays,
    expensesCoveredMxn,
    expensesActiveTotalMxn,
    expensesCoveredPct,
    settledExpensesCount: settledExpenses.length,
    activeExpensesCount: activeExpenses.length,
  };
}

export function computeWeeklyVsMonthlyAnalytics(expenses: Expense[]): WeeklyMonthlyAnalytics {
  const buckets = [
    { id: 'sem-1', label: 'Sem 1', rangeLabel: '1–7 nov', amountMxn: 0, count: 0 },
    { id: 'sem-2', label: 'Sem 2', rangeLabel: '8–14 nov', amountMxn: 0, count: 0 },
    { id: 'sem-3', label: 'Sem 3', rangeLabel: '15–21 nov', amountMxn: 0, count: 0 },
    { id: 'sem-4', label: 'Sem 4', rangeLabel: '22–30 nov', amountMxn: 0, count: 0 },
  ];

  const activeExpenses = expenses.filter((e) => e.status !== 'rechazado');

  let monthlyTotal = 0;
  let settledTotal = 0;
  let pendingTotal = 0;
  let mamaTotal = 0;
  let papaTotal = 0;

  for (const exp of activeExpenses) {
    monthlyTotal += exp.amountMxn;
    if (exp.status === 'liquidado') {
      settledTotal += exp.amountMxn;
    } else {
      pendingTotal += exp.amountMxn;
    }
    if (exp.paidBy === 'mama') {
      mamaTotal += exp.amountMxn;
    } else {
      papaTotal += exp.amountMxn;
    }

    const day = extractDayOfMonth(exp.dateLabel);
    const idx = day <= 7 ? 0 : day <= 14 ? 1 : day <= 21 ? 2 : 3;
    buckets[idx].amountMxn += exp.amountMxn;
    buckets[idx].count += 1;
  }

  const weeks: WeeklySpendBucket[] = buckets.map((b) => ({
    ...b,
    pctOfMonth: monthlyTotal > 0 ? Math.round((b.amountMxn / monthlyTotal) * 100) : 0,
  }));

  const activeWeeksCount = weeks.filter((w) => w.amountMxn > 0).length;
  const weeklyAverage = Math.round(monthlyTotal / weeks.length);
  const highestWeek = weeks.reduce(
    (best, curr) => (curr.amountMxn > best.amountMxn ? curr : best),
    weeks[0]
  );

  const mamaPct = monthlyTotal > 0 ? Math.round((mamaTotal / monthlyTotal) * 100) : 50;
  const papaPct = monthlyTotal > 0 ? 100 - mamaPct : 50;

  return {
    monthlyTotal,
    weeklyAverage,
    activeWeeksCount,
    highestWeek,
    settledTotal,
    pendingTotal,
    mamaTotal,
    papaTotal,
    mamaPct,
    papaPct,
    weeks,
  };
}

/**
 * Computes a calm 0–100 family financial health score strictly from existing expenses:
 * 1. Liquidaciones al día y comprobantes (35 pts):
 *    20 pts proporcionales a gastos liquidados + 15 pts proporcionales a comprobantes guardados.
 * 2. Equilibrio del saldo 50/50 (35 pts):
 *    35 * (1 - |saldo neto| / gasto total mensual), llegando a 35/35 cuando el saldo es $0.
 * 3. Ritmo de gasto mensual (30 pts):
 *    Evalúa la distribución de los gastos entre las semanas del mes y la ausencia de rezagos excesivos.
 */
export function computeFamilyFinancialHealth(
  expenses: Expense[],
  partialPaidMxn = 0
): FamilyFinancialHealth {
  const activeExpenses = expenses.filter((e) => e.status !== 'rechazado');
  const rejectedCount = expenses.length - activeExpenses.length;
  const analytics = computeWeeklyVsMonthlyAnalytics(expenses);
  const adjusted = computeAdjustedBalance(expenses, partialPaidMxn, 'todos');

  const totalCount = activeExpenses.length;
  const settledCount = activeExpenses.filter((e) => e.status === 'liquidado').length;
  const pendingCount = totalCount - settledCount;
  const receiptCount = activeExpenses.filter((e) => e.hasReceipt).length;

  // Factor 1: Liquidaciones al día y respaldo con comprobantes (0–35)
  const settledRatio = totalCount > 0 ? settledCount / totalCount : 1;
  const receiptRatio = totalCount > 0 ? receiptCount / totalCount : 1;
  const settlementsScore = Math.round(settledRatio * 20 + receiptRatio * 15);

  // Factor 2: Equilibrio del saldo 50/50 pendiente (0–35)
  const absNet = Math.abs(adjusted.netForMama);
  const balanceRatio =
    analytics.monthlyTotal > 0 ? Math.max(0, 1 - absNet / analytics.monthlyTotal) : 1;
  const balanceScore = Math.round(balanceRatio * 35);

  // Factor 3: Ritmo de gasto semanal (0–30)
  const activeWeekSpread = Math.min(1, analytics.activeWeeksCount / 3);
  const pendingShare =
    analytics.monthlyTotal > 0 ? analytics.pendingTotal / analytics.monthlyTotal : 0;
  const pacingScore = Math.round(activeWeekSpread * 18 + (1 - pendingShare * 0.5) * 12);

  const score = Math.max(0, Math.min(100, settlementsScore + balanceScore + pacingScore));

  let statusLabel = 'En orden y con margen';
  let summary = `Sus comprobantes están completos y el ritmo mensual es estable. Al liquidar el saldo de ${formatMxn(absNet)} quedarán totalmente al corriente.`;

  if (absNet === 0) {
    statusLabel = 'Equilibrio al día';
    summary =
      'Todos los gastos compartidos están liquidados al 50/50 y respaldados con comprobante. Buen orden para Sofía y Mateo.';
  } else if (score >= 85) {
    statusLabel = 'Muy buen equilibrio';
    summary = `Llevan un excelente control 50/50 con comprobantes completos. Solo resta cerrar ${formatMxn(absNet)} cuando les resulte cómodo.`;
  } else if (score < 65) {
    statusLabel = 'Conviene cerrar el mes';
    summary = `Hay ${pendingCount} gastos pendientes por revisar juntos (${formatMxn(absNet)}). Un cierre tranquilo esta semana devolverá el equilibrio.`;
  }

  const netLabel =
    adjusted.netForMama > 0
      ? `+${formatMxn(adjusted.netForMama)} por recibir`
      : adjusted.netForMama < 0
        ? `-${formatMxn(adjusted.netForMama)} por pagar`
        : '$0 MXN · al corriente';

  const factors: FinancialHealthFactor[] = [
    {
      id: 'liquidaciones',
      label: 'Liquidaciones al día',
      detail: `${settledCount} de ${totalCount} cerrados · ${Math.round(receiptRatio * 100)}% con ticket`,
      score: settlementsScore,
      maxScore: 35,
    },
    {
      id: 'saldo',
      label: 'Equilibrio del saldo 50/50',
      detail: netLabel,
      score: balanceScore,
      maxScore: 35,
    },
    {
      id: 'ritmo',
      label: 'Ritmo de gasto mensual',
      detail: `${formatMxn(analytics.weeklyAverage)} promedio semanal`,
      score: pacingScore,
      maxScore: 30,
    },
  ];

  return {
    score,
    statusLabel,
    summary,
    factors,
    totalSpent: analytics.monthlyTotal,
    mamaTotal: analytics.mamaTotal,
    papaTotal: analytics.papaTotal,
    mamaPct: analytics.mamaPct,
    papaPct: analytics.papaPct,
    settledCount,
    pendingCount,
    rejectedCount,
    receiptCount,
    netForMama: adjusted.netForMama,
    weeklyAverage: analytics.weeklyAverage,
  };
}
