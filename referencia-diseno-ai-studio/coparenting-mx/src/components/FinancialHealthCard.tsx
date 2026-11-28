import { ArrowRight, BarChart3, ShieldCheck } from 'lucide-react';
import { motion } from 'motion/react';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type { Expense, ScreenId } from '../types';
import { computeFamilyFinancialHealth } from '../utils/financialHealth';
import {
  AnimatedBar,
  AnimatedCount,
  EASE_EMPHATIC,
  usePrefersReducedMotion,
} from './MotionPrimitives';

interface FinancialHealthCardProps {
  expenses: Expense[];
  partialPaidMxn?: number;
  onNavigate?: (screen: ScreenId) => void;
}

export function FinancialHealthCard({
  expenses,
  partialPaidMxn = 0,
  onNavigate,
}: FinancialHealthCardProps) {
  const reduced = usePrefersReducedMotion();
  const health = computeFamilyFinancialHealth(expenses, partialPaidMxn);

  const radius = 34;
  const circumference = 2 * Math.PI * radius;
  const targetOffset = circumference * (1 - health.score / 100);

  return (
    <section
      aria-label="Salud financiera familiar"
      className="ui-card space-y-4"
    >
      {/* Header + calm gauge */}
      <div className="flex items-start justify-between gap-4">
        <div className="min-w-0 space-y-1">
          <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD]">
            <ShieldCheck className="w-4 h-4 shrink-0" aria-hidden="true" />
            <span className="type-section-label">Salud financiera familiar</span>
          </div>
          <h3 className="type-section text-[#1F2933] dark:text-[#F4F1EA]">
            {health.statusLabel}
          </h3>
          <p className="type-body-sm text-[#465363] dark:text-[#C8D6E8] leading-relaxed">
            {health.summary}
          </p>
        </div>

        {/* Calm circular 0–100 score ring */}
        <div
          className="relative w-20 h-20 shrink-0"
          role="img"
          aria-label={`Puntaje de salud financiera familiar: ${health.score} de 100`}
        >
          <svg viewBox="0 0 84 84" className="w-full h-full -rotate-90">
            <circle
              cx="42"
              cy="42"
              r={radius}
              fill="none"
              strokeWidth="7"
              className="stroke-[#EFE6D8] dark:stroke-[#1C3257]"
            />
            <motion.circle
              cx="42"
              cy="42"
              r={radius}
              fill="none"
              strokeWidth="7"
              strokeLinecap="round"
              strokeDasharray={circumference}
              initial={reduced ? false : { strokeDashoffset: circumference }}
              animate={{ strokeDashoffset: targetOffset }}
              transition={{ duration: reduced ? 0 : 0.78, ease: EASE_EMPHATIC }}
              className="stroke-[#1E3A8A] dark:stroke-[#60A5FA]"
            />
          </svg>
          <div className="absolute inset-0 flex flex-col items-center justify-center text-center leading-none">
            <span className="type-section text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums">
              <AnimatedCount value={health.score} durationMs={640} />
            </span>
            <span className="text-[11px] font-semibold text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums mt-0.5">
              / 100
            </span>
          </div>
        </div>
      </div>

      {/* 3 transparent contributing factors — visible immediately, no filters */}
      <div className="pt-3 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 space-y-3">
        {health.factors.map((factor, idx) => (
          <div key={factor.id} className="space-y-1.5">
            <div className="flex items-baseline justify-between gap-2 flex-wrap">
              <span className="type-label text-[#1F2933] dark:text-[#F4F1EA]">
                {factor.label}
              </span>
              <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums">
                {factor.detail}
              </span>
            </div>
            <AnimatedBar
              fraction={factor.maxScore > 0 ? factor.score / factor.maxScore : 0}
              delay={0.1 + idx * 0.06}
              heightClassName="h-1.5"
              ariaLabel={`${factor.label}: ${factor.score} de ${factor.maxScore} puntos`}
            />
          </div>
        ))}
      </div>

      {/* Calm secondary links to Gastos & Reportes when rendered on Inicio */}
      {onNavigate && (
        <div className="pt-2 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 flex items-center gap-2">
          <button
            type="button"
            onClick={() => onNavigate('gastos')}
            className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonMuted} flex-1 type-body-sm`}
          >
            <span>Ir a Gastos</span>
            <ArrowRight className="w-4 h-4 shrink-0" />
          </button>
          <button
            type="button"
            onClick={() => onNavigate('reportes')}
            className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonMuted} flex-1 type-body-sm`}
          >
            <BarChart3 className="w-4 h-4 shrink-0" />
            <span>Reportes</span>
          </button>
        </div>
      )}
    </section>
  );
}
