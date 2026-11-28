import { CheckCircle2, Clock, X } from 'lucide-react';
import { motion } from 'motion/react';
import { useEffect, useRef, useState } from 'react';
import { formatMxn } from '../data/mockData';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type { Expense } from '../types';
import { computeAdjustedBalance } from '../utils/financialHealth';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import { NumericAmountKeypad } from './AndroidMobilePrimitives';
import {
  AnimatedSuccessCheck,
  CountUpMxn,
  DraggableBottomSheet,
  EASE_OUT_SOFT,
  HapticButton,
  REDUCED_FADE_TRANSITION,
  SPRING_SHARED,
  usePrefersReducedMotion,
} from './MotionPrimitives';

interface SettleModalProps {
  open: boolean;
  expenses: Expense[];
  partialPaidMxn?: number;
  initialMode?: 'total' | 'parcial';
  onClose: () => void;
  onConfirmSettle: (method: string) => void;
  onConfirmPartialSettle: (amountMxn: number, method: string) => void;
}

const METHODS = ['Transferencia SPEI', 'Efectivo', 'Depósito bancario'];

export function SettleModal({
  open,
  expenses,
  partialPaidMxn = 0,
  initialMode = 'total',
  onClose,
  onConfirmSettle,
  onConfirmPartialSettle,
}: SettleModalProps) {
  const [mode, setMode] = useState<'total' | 'parcial'>(initialMode);
  const [partialStr, setPartialStr] = useState('1000');
  const [partialError, setPartialError] = useState('');
  const [method, setMethod] = useState(METHODS[0]);
  const [confirmedState, setConfirmedState] = useState<{
    isPartial: boolean;
    paidAmount: number;
    remainingAmount: number;
    method: string;
  } | null>(null);
  const timerRef = useRef<number | null>(null);
  const reduced = usePrefersReducedMotion();

  const pendingExpenses = expenses.filter((e) => e.status === 'pendiente');
  const adjusted = computeAdjustedBalance(expenses, partialPaidMxn, 'todos');
  const remainingAbs = Math.abs(adjusted.netForMama);

  useEffect(() => {
    if (open) {
      setMode(initialMode);
      const suggested =
        remainingAbs >= 1850
          ? 1000
          : remainingAbs > 200
            ? Math.round(remainingAbs / 2 / 50) * 50
            : Math.max(1, Math.floor(remainingAbs / 2));
      setPartialStr(suggested > 0 ? String(suggested) : '');
      setPartialError('');
      setConfirmedState(null);
    }
  }, [open, initialMode, remainingAbs]);

  useEffect(() => {
    return () => {
      if (timerRef.current) window.clearTimeout(timerRef.current);
    };
  }, []);

  useEffect(() => {
    if (!open) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !confirmedState) {
        e.preventDefault();
        onClose();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [open, confirmedState, onClose]);

  const parsedPartial = Math.round(Number(partialStr.replace(/[^0-9.]/g, '')) || 0);
  const previewRemaining = Math.max(0, remainingAbs - parsedPartial);
  const payerName = adjusted.netForMama >= 0 ? 'Carlos (Papá)' : 'Mariana (Mamá)';
  const receiverName = adjusted.netForMama >= 0 ? 'Mariana (Mamá)' : 'Carlos (Papá)';

  const handleClose = () => {
    if (confirmedState) return;
    onClose();
  };

  const handleConfirm = () => {
    if (confirmedState || pendingExpenses.length === 0) return;

    if (mode === 'parcial') {
      if (!parsedPartial || parsedPartial <= 0) {
        setPartialError('Ingresa un abono mayor a $0 MXN.');
        return;
      }
      if (parsedPartial >= remainingAbs) {
        setPartialError(
          `Para abonar ${formatMxn(remainingAbs)} o más, elige «Liquidación total».`
        );
        return;
      }
      setPartialError('');
      const rem = remainingAbs - parsedPartial;
      setConfirmedState({
        isPartial: true,
        paidAmount: parsedPartial,
        remainingAmount: rem,
        method,
      });
      if (timerRef.current) window.clearTimeout(timerRef.current);
      timerRef.current = window.setTimeout(
        () => {
          onConfirmPartialSettle(parsedPartial, method);
          setConfirmedState(null);
          onClose();
        },
        reduced ? 750 : 1200
      );
      return;
    }

    triggerAndroidHaptic('confirm');
    setConfirmedState({
      isPartial: false,
      paidAmount: remainingAbs,
      remainingAmount: 0,
      method,
    });
    if (timerRef.current) window.clearTimeout(timerRef.current);
    timerRef.current = window.setTimeout(
      () => {
        onConfirmSettle(method);
        setConfirmedState(null);
        onClose();
      },
      reduced ? 650 : 1050
    );
  };

  return (
    <DraggableBottomSheet
      open={open}
      onClose={handleClose}
      ariaLabel="Liquidación formal de gastos"
      disableDismiss={Boolean(confirmedState)}
      enableSnapPoints
      initialSnap="full"
    >
      {confirmedState ? (
        <motion.div
          key="settle-confirmed-success"
          initial={reduced ? { opacity: 0 } : { opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={
            reduced
              ? REDUCED_FADE_TRANSITION
              : { duration: 0.28, ease: EASE_OUT_SOFT }
          }
          className="py-8 text-center space-y-4"
          role="status"
          aria-live="polite"
        >
          <AnimatedSuccessCheck />
          <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
            {confirmedState.isPartial ? 'Pago parcial confirmado' : '¡Saldo liquidado!'}
          </h2>
          <p className="type-body-sm text-[#465363] dark:text-[#D5DFEC]">
            {confirmedState.isPartial
              ? `Se registró un abono de ${formatMxn(confirmedState.paidAmount)} por ${confirmedState.method}. Resto pendiente: ${formatMxn(confirmedState.remainingAmount)}.`
              : `Confirmado con check por ${formatMxn(confirmedState.paidAmount)} (${confirmedState.method}). Todos los gastos pendientes quedaron liquidados.`}
          </p>
        </motion.div>
      ) : (
        <>
          <div className="flex items-center justify-between gap-2 mb-4">
            <div>
              <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Liquidación formal
              </h2>
              <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF]">
                Corte al domingo 22 de noviembre de 2026
              </p>
            </div>
            <button
              type="button"
              onClick={handleClose}
              aria-label="Cerrar liquidación"
              className="min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 press-spring cursor-pointer"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          {/* Relevium clarity card with shared-element continuity from Gastos/Inicio balance */}
          <motion.div
            layout={!reduced}
            layoutId={reduced ? undefined : 'shared-balance-settle'}
            transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
            className="ui-card space-y-2 mb-4"
          >
            <div className="flex items-center justify-between gap-2 type-body-sm text-[#465363] dark:text-[#B8C9DF]">
              <span>Pagado por Mamá (Mariana)</span>
              <span className="font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums">
                {formatMxn(adjusted.mamaPaid)}
              </span>
            </div>
            <div className="flex items-center justify-between gap-2 type-body-sm text-[#465363] dark:text-[#B8C9DF]">
              <span>Pagado por Papá (Carlos)</span>
              <span className="font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums">
                {formatMxn(adjusted.papaPaid)}
              </span>
            </div>
            <div className="h-px bg-[#1E3A8A]/10 dark:bg-[#93C5FD]/14 my-2" />
            <div className="flex items-center justify-between gap-2 type-body-sm text-[#465363] dark:text-[#B8C9DF]">
              <span>Gastos pendientes ({pendingExpenses.length})</span>
              <span className="font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums">
                {formatMxn(adjusted.totalPending)}
              </span>
            </div>
            {adjusted.partialAppliedMxn > 0 && (
              <div className="flex items-center justify-between gap-2 type-body-sm text-[#1E3A8A] dark:text-[#93C5FD]">
                <span className="inline-flex items-center gap-1.5 font-semibold">
                  <CheckCircle2 className="w-4 h-4 shrink-0" />
                  <span>Abono parcial confirmado</span>
                </span>
                <span className="font-bold tabular-nums">
                  -{formatMxn(adjusted.partialAppliedMxn)}
                </span>
              </div>
            )}

            <div className="mt-3 rounded-xl bg-[#EBF2FF] dark:bg-[#1D355C] p-4 space-y-2">
              <div className="flex items-center justify-between gap-2">
                <div>
                  <div className="type-body-sm font-bold text-[#1E3A8A] dark:text-[#A5CEFE]">
                    {adjusted.netForMama >= 0
                      ? 'Por recibir (Mariana)'
                      : 'Por pagar (Mariana)'}
                  </div>
                  <div className="type-label text-[#1E3A8A] dark:text-[#CFE4FE] mt-0.5">
                    {payerName} transfiere a {receiverName}
                  </div>
                </div>
                <div className="type-section text-[#1E3A8A] dark:text-[#A5CEFE] tabular-nums shrink-0">
                  <CountUpMxn value={adjusted.netForMama} durationMs={520} />
                </div>
              </div>
              <div className="pt-2 border-t border-[#1E3A8A]/12 dark:border-[#93C5FD]/18 type-label text-[#1E3A8A] dark:text-[#CFE4FE] flex items-center gap-1.5">
                <Clock className="w-3.5 h-3.5 shrink-0" />
                <span>Corte al 22 nov 2026 · Se confirma con check al registrar</span>
              </div>
            </div>
          </motion.div>

          {/* Mode switch: Liquidación total vs Pago parcial (Prototype Flow exception state) */}
          {remainingAbs > 1 && (
            <div className="mb-4 space-y-3">
              <span className="block type-section-label text-[#465363] dark:text-[#B8C9DF]">
                Tipo de cierre
              </span>
              <div className="grid grid-cols-2 gap-2">
                <button
                  type="button"
                  onClick={() => {
                    setMode('total');
                    setPartialError('');
                  }}
                  className={`${UI_CONTROL_CLASSES.chipMd} type-body-sm font-semibold border ${
                    mode === 'total'
                      ? 'ui-glass-btn-primary'
                      : 'ui-glass-btn-secondary'
                  }`}
                >
                  Liquidación total
                </button>
                <button
                  type="button"
                  onClick={() => {
                    setMode('parcial');
                    setPartialError('');
                  }}
                  className={`${UI_CONTROL_CLASSES.chipMd} type-body-sm font-semibold border ${
                    mode === 'parcial'
                      ? 'ui-glass-btn-primary'
                      : 'ui-glass-btn-secondary'
                  }`}
                >
                  Pago parcial
                </button>
              </div>

              {mode === 'parcial' && (
                <div className="ui-surface-muted p-4 space-y-3">
                  <div>
                    <label
                      htmlFor="partial-settle-amount"
                      className="block type-label text-[#374151] dark:text-[#D5DFEC] mb-1.5"
                    >
                      Monto del abono parcial (MXN)
                    </label>
                    <div className="relative">
                      <span className="absolute left-4 top-1/2 -translate-y-1/2 type-body font-bold text-[#465363] dark:text-[#B8C9DF]">
                        $
                      </span>
                      <input
                        id="partial-settle-amount"
                        type="text"
                        inputMode="none"
                        readOnly
                        value={
                          partialStr
                            ? Number(partialStr).toLocaleString('es-MX')
                            : ''
                        }
                        placeholder="0"
                        className={`${UI_CONTROL_CLASSES.inputMd} w-full !pl-8 type-section font-bold tabular-nums text-[#1E3A8A] dark:text-[#93C5FD]`}
                      />
                    </div>
                  </div>
                  <NumericAmountKeypad
                    value={partialStr}
                    maxValue={Math.max(1, remainingAbs - 1)}
                    onChange={(next) => {
                      setPartialStr(next);
                      setPartialError('');
                    }}
                  />
                  <div className="flex items-center justify-between gap-2 type-body-sm">
                    <span className="text-[#465363] dark:text-[#C8D6E8]">
                      Resto pendiente tras abono:
                    </span>
                    <span className="font-bold text-[#92400E] dark:text-[#FCD34D] tabular-nums">
                      {formatMxn(previewRemaining)}
                    </span>
                  </div>
                  {partialError && (
                    <p className="type-label text-[#B83B1F] dark:text-[#FFA28B]">
                      {partialError}
                    </p>
                  )}
                </div>
              )}
            </div>
          )}

          <div className="mb-4">
            <h3 className="type-section-label text-[#465363] dark:text-[#B8C9DF] mb-2">
              Gastos incluidos ({pendingExpenses.length})
            </h3>
            <div className="ui-surface-muted divide-y divide-[#1E3A8A]/8 dark:divide-[#93C5FD]/12 max-h-40 overflow-y-auto">
              {pendingExpenses.map((exp) => (
                <div
                  key={exp.id}
                  className="px-4 py-2 flex items-center justify-between gap-2 type-body-sm"
                >
                  <div className="min-w-0">
                    <div className="font-semibold text-[#1F2933] dark:text-[#F4F1EA] leading-snug">
                      {exp.concept}
                    </div>
                    <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                      {exp.paidBy === 'mama' ? 'Pagó Mamá' : 'Pagó Papá'} · {exp.dateLabel}
                    </div>
                  </div>
                  <span className="font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums shrink-0">
                    {formatMxn(exp.amountMxn)}
                  </span>
                </div>
              ))}
            </div>
          </div>

          <div className="mb-6">
            <span className="block type-section-label text-[#465363] dark:text-[#B8C9DF] mb-2">
              Forma de pago acordada
            </span>
            <div className="grid grid-cols-3 gap-2">
              {METHODS.map((m) => (
                <button
                  key={m}
                  type="button"
                  onClick={() => setMethod(m)}
                  className={`${UI_CONTROL_CLASSES.chipMd} !px-2 type-label border ${
                    method === m
                      ? 'ui-glass-btn-primary'
                      : 'ui-glass-btn-secondary'
                  }`}
                >
                  {m}
                </button>
              ))}
            </div>
          </div>

          <HapticButton
            type="button"
            disabled={pendingExpenses.length === 0}
            onClick={handleConfirm}
            className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} w-full type-body`}
          >
            {mode === 'parcial'
              ? `Confirmar pago de ${formatMxn(Math.max(0, parsedPartial))}`
              : 'Confirmar pago y liquidar'}
          </HapticButton>
        </>
      )}
    </DraggableBottomSheet>
  );
}
