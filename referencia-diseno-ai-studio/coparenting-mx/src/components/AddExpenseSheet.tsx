import { ArrowLeft, ArrowRight, Camera, Check, CheckCircle2, Clock, Trash2, X } from 'lucide-react';
import { motion } from 'motion/react';
import { useEffect, useRef, useState, type ChangeEvent, type RefObject } from 'react';
import { formatMxn } from '../data/mockData';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type { ChildFilter, Expense, ExpenseCategory, ParentRole } from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import { NumericAmountKeypad } from './AndroidMobilePrimitives';
import {
  AnimatedSuccessCheck,
  DraggableBottomSheet,
  EASE_OUT_SOFT,
  usePrefersReducedMotion,
} from './MotionPrimitives';

interface AddExpenseSheetProps {
  open: boolean;
  onClose: () => void;
  onAddExpense: (expense: Omit<Expense, 'id'>) => void;
  returnFocusRef?: RefObject<HTMLButtonElement | null>;
}

const CATEGORIES: ExpenseCategory[] = [
  'Colegiatura',
  'Útiles',
  'Doctor',
  'Ropa',
  'Actividades',
  'Otros',
];

const STEPS = [
  { num: 1, label: 'Datos' },
  { num: 2, label: 'Reparto 50/50' },
  { num: 3, label: 'Confirmación' },
] as const;

const FOCUSABLE_SELECTOR =
  'button:not([disabled]), [href], input:not([disabled]), select:not([disabled]), textarea:not([disabled]), [tabindex]:not([tabindex="-1"])';

export function AddExpenseSheet({
  open,
  onClose,
  onAddExpense,
  returnFocusRef,
}: AddExpenseSheetProps) {
  const [step, setStep] = useState<1 | 2 | 3>(1);
  const [concept, setConcept] = useState('');
  const [amountStr, setAmountStr] = useState('');
  const [category, setCategory] = useState<ExpenseCategory>('Útiles');
  const [child, setChild] = useState<ChildFilter>('sofia');
  const [paidBy, setPaidBy] = useState<ParentRole>('mama');
  const [hasReceipt, setHasReceipt] = useState(true);
  const [receiptPhotoUrl, setReceiptPhotoUrl] = useState<string | undefined>(undefined);
  const [receiptPhotoName, setReceiptPhotoName] = useState<string | undefined>(undefined);
  const [error, setError] = useState('');
  const [savedSummary, setSavedSummary] = useState<{
    concept: string;
    amount: number;
    paidBy: ParentRole;
    child: ChildFilter;
    hasReceipt: boolean;
  } | null>(null);

  const sheetRef = useRef<HTMLDivElement>(null);
  const conceptInputRef = useRef<HTMLInputElement>(null);
  const cameraInputRef = useRef<HTMLInputElement>(null);
  const wasOpenRef = useRef(false);
  const reduced = usePrefersReducedMotion();

  const resetForm = () => {
    setStep(1);
    setConcept('');
    setAmountStr('');
    setCategory('Útiles');
    setChild('sofia');
    setPaidBy('mama');
    setHasReceipt(true);
    setReceiptPhotoUrl(undefined);
    setReceiptPhotoName(undefined);
    setError('');
    setSavedSummary(null);
  };

  const handleReceiptCameraCapture = (e: ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    triggerAndroidHaptic('confirm');
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result === 'string') {
        setReceiptPhotoUrl(reader.result);
        setReceiptPhotoName(file.name);
        setHasReceipt(true);
      }
    };
    reader.readAsDataURL(file);
  };

  // Move focus into sheet on open & restore focus to center + button on close
  useEffect(() => {
    if (open) {
      wasOpenRef.current = true;
      const frame = window.requestAnimationFrame(() => {
        if (conceptInputRef.current) {
          conceptInputRef.current.focus();
        } else {
          sheetRef.current?.focus();
        }
      });
      return () => window.cancelAnimationFrame(frame);
    }

    if (wasOpenRef.current) {
      wasOpenRef.current = false;
      resetForm();
      const frame = window.requestAnimationFrame(() => {
        returnFocusRef?.current?.focus();
      });
      return () => window.cancelAnimationFrame(frame);
    }
  }, [open, returnFocusRef]);

  // Focus trap (Tab / Shift+Tab) + Escape key close while open
  useEffect(() => {
    if (!open) return;

    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        resetForm();
        onClose();
        return;
      }

      if (e.key !== 'Tab') return;

      const container = sheetRef.current;
      if (!container) return;

      const focusables = Array.from(
        container.querySelectorAll<HTMLElement>(FOCUSABLE_SELECTOR)
      ).filter((el) => el.offsetParent !== null);

      if (focusables.length === 0) {
        e.preventDefault();
        container.focus();
        return;
      }

      const first = focusables[0];
      const last = focusables[focusables.length - 1];
      const active = document.activeElement as HTMLElement | null;

      if (e.shiftKey) {
        if (!active || active === first || !container.contains(active)) {
          e.preventDefault();
          last.focus();
        }
      } else {
        if (!active || active === last || !container.contains(active)) {
          e.preventDefault();
          first.focus();
        }
      }
    };

    document.addEventListener('keydown', handleKeyDown);
    return () => document.removeEventListener('keydown', handleKeyDown);
  }, [open, onClose]);

  const parsedAmount = Number(amountStr.replace(/[^0-9.]/g, ''));
  const halfAmount = parsedAmount > 0 ? parsedAmount / 2 : 0;

  const handleClose = () => {
    resetForm();
    onClose();
  };

  const handleNextStep = () => {
    if (!concept.trim()) {
      setError('Escribe un concepto breve (ej. Útiles o Farmacia).');
      return;
    }
    if (!parsedAmount || parsedAmount <= 0) {
      setError('Ingresa un monto mayor a $0 MXN.');
      return;
    }
    setError('');
    setStep(2);
  };

  const handleConfirmRegister = (e: React.FormEvent) => {
    e.preventDefault();
    if (step === 1) {
      handleNextStep();
      return;
    }
    if (savedSummary) return;

    const payload: Omit<Expense, 'id'> = {
      concept: concept.trim(),
      category,
      amountMxn: Math.round(parsedAmount),
      dateLabel: '22 nov 2026',
      paidBy,
      child,
      hasReceipt,
      receiptImageUrl: receiptPhotoUrl,
      receiptNote: receiptPhotoUrl
        ? `Ticket escaneado con cámara (${receiptPhotoName ?? '22 nov 2026'})`
        : hasReceipt
          ? 'Foto de ticket adjunta desde celular (22 nov 2026)'
          : undefined,
      status: 'pendiente',
    };

    triggerAndroidHaptic('confirm');
    onAddExpense(payload);
    setSavedSummary({
      concept: payload.concept,
      amount: payload.amountMxn,
      paidBy: payload.paidBy,
      child: payload.child,
      hasReceipt: payload.hasReceipt,
    });
    setStep(3);
  };

  const payerName = paidBy === 'mama' ? 'Mariana (Mamá)' : 'Carlos (Papá)';
  const counterpartyName = paidBy === 'mama' ? 'Carlos (Papá)' : 'Mariana (Mamá)';

  return (
    <DraggableBottomSheet
      open={open}
      onClose={handleClose}
      ariaLabel="Registrar nuevo gasto"
      sheetRef={sheetRef}
      enableSnapPoints
      initialSnap="full"
    >
      {/* Header + Relevium Stepper */}
      <div className="space-y-3 mb-4">
        <div className="flex items-center justify-between gap-2">
          <div>
            <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
              Registrar gasto 50/50
            </h2>
            <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF]">
              Paso {step} de 3 ·{' '}
              {step === 1
                ? 'Concepto y monto'
                : step === 2
                  ? 'Quién pagó y comprobante'
                  : 'Estado registrado'}
            </p>
          </div>
          <button
            type="button"
            onClick={handleClose}
            aria-label="Cerrar formulario"
            className="min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 press-spring cursor-pointer"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Clear 3-step visual progress bar */}
        <ol
          aria-label="Pasos para registrar gasto"
          className="grid grid-cols-3 gap-2"
        >
          {STEPS.map((s) => {
            const isCompleted = step > s.num || (step === 3 && s.num === 3);
            const isCurrent = step === s.num;
            return (
              <li
                key={s.num}
                className={`ui-chip-sm text-center type-label transition-colors ${
                  isCompleted
                    ? 'bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#A5CEFE]'
                    : isCurrent
                      ? 'bg-[#1E3A8A] dark:bg-[#1D4ED8] text-white'
                      : 'ui-surface-muted text-[#4E5B6B] dark:text-[#9DB3CE]'
                }`}
              >
                {isCompleted ? (
                  <Check className="w-3.5 h-3.5 shrink-0" strokeWidth={2.8} />
                ) : (
                  <span className="tabular-nums">{s.num}.</span>
                )}
                <span>{s.label}</span>
              </li>
            );
          })}
        </ol>
      </div>

      {step === 3 && savedSummary ? (
        <motion.div
          key="expense-saved-success"
          initial={reduced ? false : { opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: reduced ? 0 : 0.26, ease: EASE_OUT_SOFT }}
          className="py-4 space-y-4"
          role="status"
          aria-live="polite"
        >
          <div className="text-center space-y-3">
            <AnimatedSuccessCheck />
            <div className="space-y-1">
              <h3 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Gasto registrado
              </h3>
              <div className="inline-flex items-center gap-1.5 ui-chip-sm ui-surface-amber type-label">
                <Clock className="w-3.5 h-3.5 shrink-0" />
                <span>Pendiente de liquidación</span>
              </div>
            </div>
          </div>

          <div className="ui-card space-y-2.5">
            <div className="flex items-center justify-between gap-2 type-body-sm">
              <span className="text-[#465363] dark:text-[#B8C9DF]">Concepto</span>
              <span className="font-semibold text-[#1F2933] dark:text-[#F4F1EA] text-right">
                {savedSummary.concept}
              </span>
            </div>
            <div className="flex items-center justify-between gap-2 type-body-sm">
              <span className="text-[#465363] dark:text-[#B8C9DF]">Monto total</span>
              <span className="font-bold text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums">
                {formatMxn(savedSummary.amount)}
              </span>
            </div>
            <div className="flex items-center justify-between gap-2 type-body-sm">
              <span className="text-[#465363] dark:text-[#B8C9DF]">Pagó</span>
              <span className="font-semibold text-[#1F2933] dark:text-[#F4F1EA]">
                {savedSummary.paidBy === 'mama' ? 'Mariana (Mamá)' : 'Carlos (Papá)'}
              </span>
            </div>
            <div className="flex items-center justify-between gap-2 type-body-sm">
              <span className="text-[#465363] dark:text-[#B8C9DF]">50% por liquidar</span>
              <span className="font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums">
                {formatMxn(savedSummary.amount / 2)} ·{' '}
                {savedSummary.paidBy === 'mama' ? 'Carlos' : 'Mariana'}
              </span>
            </div>
            <div className="pt-2 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 flex items-center gap-2 type-label text-[#1E3A8A] dark:text-[#A5CEFE]">
              <CheckCircle2 className="w-4 h-4 shrink-0" />
              <span>
                {savedSummary.hasReceipt
                  ? 'Comprobante adjunto y visible para ambos padres'
                  : 'Registrado sin foto · puedes agregar ticket después'}
              </span>
            </div>
          </div>

          <button
            type="button"
            onClick={handleClose}
            className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} w-full type-body`}
          >
            Listo, ver en Gastos
          </button>
        </motion.div>
      ) : (
        <form onSubmit={handleConfirmRegister} className="space-y-4">
          {step === 1 ? (
            <motion.div
              key="add-expense-step-1"
              initial={reduced ? false : { opacity: 0, x: -10 }}
              animate={{ opacity: 1, x: 0 }}
              transition={{ duration: reduced ? 0 : 0.2, ease: EASE_OUT_SOFT }}
              className="space-y-4"
            >
              <div>
                <label
                  htmlFor="exp-concept"
                  className="block type-label text-[#374151] dark:text-[#D5DFEC] mb-2"
                >
                  Concepto
                </label>
                <input
                  ref={conceptInputRef}
                  id="exp-concept"
                  type="text"
                  value={concept}
                  onChange={(e) => {
                    setConcept(e.target.value);
                    setError('');
                  }}
                  placeholder="Ej. Tenis, farmacia, útiles"
                  className={`${UI_CONTROL_CLASSES.inputMd} w-full type-body`}
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label
                    htmlFor="exp-amount"
                    className="block type-label text-[#374151] dark:text-[#D5DFEC] mb-1.5"
                  >
                    Monto total (MXN)
                  </label>
                  <div className="relative">
                    <span className="absolute left-3.5 top-1/2 -translate-y-1/2 type-body font-bold text-[#465363] dark:text-[#B8C9DF]">
                      $
                    </span>
                    <input
                      id="exp-amount"
                      type="text"
                      inputMode="none"
                      readOnly
                      value={amountStr ? Number(amountStr).toLocaleString('es-MX') : ''}
                      placeholder="0"
                      aria-label="Monto total en pesos mexicanos"
                      className={`${UI_CONTROL_CLASSES.inputMd} w-full !pl-8 type-section font-bold tabular-nums text-[#1E3A8A] dark:text-[#93C5FD]`}
                    />
                  </div>
                </div>

                <div>
                  <label
                    htmlFor="exp-category"
                    className="block type-label text-[#374151] dark:text-[#D5DFEC] mb-1.5"
                  >
                    Categoría
                  </label>
                  <select
                    id="exp-category"
                    value={category}
                    onChange={(e) => {
                      triggerAndroidHaptic('tap');
                      setCategory(e.target.value as ExpenseCategory);
                    }}
                    className={`${UI_CONTROL_CLASSES.selectMd} w-full type-body-sm font-semibold`}
                  >
                    {CATEGORIES.map((cat) => (
                      <option key={cat} value={cat}>
                        {cat}
                      </option>
                    ))}
                  </select>
                </div>
              </div>

              {/* Integrated Android thumb-zone numeric keypad + quick amount increments */}
              <NumericAmountKeypad
                value={amountStr}
                onChange={(next) => {
                  setAmountStr(next);
                  setError('');
                }}
              />

              {halfAmount > 0 && (
                <div className="ui-surface-muted p-3.5 flex items-center justify-between gap-2 type-body-sm">
                  <span className="text-[#465363] dark:text-[#B8C9DF]">
                    Aporte 50% por progenitor:
                  </span>
                  <span className="type-card font-bold text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums">
                    {formatMxn(halfAmount)}
                  </span>
                </div>
              )}

              {error && (
                <p className="type-body-sm font-semibold text-[#B83B1F] dark:text-[#FFA28B]">
                  {error}
                </p>
              )}

              <button
                type="button"
                onClick={() => {
                  triggerAndroidHaptic('tap');
                  handleNextStep();
                }}
                className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} w-full type-body`}
              >
                <span>Continuar al reparto 50/50</span>
                <ArrowRight className="w-4 h-4 shrink-0" />
              </button>
            </motion.div>
          ) : (
            <motion.div
              key="add-expense-step-2"
              initial={reduced ? false : { opacity: 0, x: 10 }}
              animate={{ opacity: 1, x: 0 }}
              transition={{ duration: reduced ? 0 : 0.2, ease: EASE_OUT_SOFT }}
              className="space-y-4"
            >
              <div>
                <span className="block type-label text-[#374151] dark:text-[#D5DFEC] mb-2">
                  ¿Para quién es?
                </span>
                <div className="grid grid-cols-3 gap-2">
                  {(
                    [
                      { id: 'sofia', label: 'Sofía' },
                      { id: 'mateo', label: 'Mateo' },
                      { id: 'todos', label: 'Ambos' },
                    ] as { id: ChildFilter; label: string }[]
                  ).map((opt) => (
                    <button
                      key={opt.id}
                      type="button"
                      onClick={() => setChild(opt.id)}
                      className={`${UI_CONTROL_CLASSES.chipMd} type-body-sm font-semibold border ${
                        child === opt.id
                          ? 'ui-glass-btn-primary'
                          : 'ui-glass-btn-secondary'
                      }`}
                    >
                      {opt.label}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <span className="block type-label text-[#374151] dark:text-[#D5DFEC] mb-2">
                  ¿Quién pagó?
                </span>
                <div className="grid grid-cols-2 gap-2">
                  <button
                    type="button"
                    onClick={() => setPaidBy('mama')}
                    className={`${UI_CONTROL_CLASSES.chipMd} type-body-sm font-semibold border ${
                      paidBy === 'mama'
                        ? 'ui-glass-btn-primary'
                        : 'ui-glass-btn-secondary'
                    }`}
                  >
                    Mamá (Mariana)
                  </button>
                  <button
                    type="button"
                    onClick={() => setPaidBy('papa')}
                    className={`${UI_CONTROL_CLASSES.chipMd} type-body-sm font-semibold border ${
                      paidBy === 'papa'
                        ? 'ui-glass-btn-primary'
                        : 'ui-glass-btn-secondary'
                    }`}
                  >
                    Papá (Carlos)
                  </button>
                </div>
              </div>

              {/* Android Camera Receipt Scanner */}
              <div className="space-y-2.5">
                <input
                  ref={cameraInputRef}
                  type="file"
                  accept="image/*"
                  capture="environment"
                  onChange={handleReceiptCameraCapture}
                  className="hidden"
                  aria-label="Tomar foto del ticket con cámara"
                />

                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => {
                      triggerAndroidHaptic('tap');
                      cameraInputRef.current?.click();
                    }}
                    className={`${UI_CONTROL_CLASSES.buttonLg} flex-1 !justify-start border text-left ${
                      receiptPhotoUrl
                        ? 'bg-[#EBF2FF]/85 dark:bg-[#1D355C]/85 border-[#1E3A8A]/45 dark:border-[#93C5FD]/50 text-[#1E3A8A] dark:text-[#BFDBFE]'
                        : 'ui-glass-btn-secondary !border-dashed'
                    }`}
                  >
                    <div className="w-10 h-10 rounded-xl bg-[#1D4ED8]/14 dark:bg-[#93C5FD]/18 text-[#1D4ED8] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
                      <Camera className="w-5 h-5" />
                    </div>
                    <div className="min-w-0">
                      <div className="type-body-sm font-bold">
                        {receiptPhotoUrl
                          ? 'Foto de ticket capturada · Cambiar'
                          : 'Escanear ticket con cámara'}
                      </div>
                      <div className="type-label opacity-85 mt-0.5 truncate">
                        {receiptPhotoName ?? 'Abre la cámara trasera para adjuntar al instante'}
                      </div>
                    </div>
                  </button>

                  {receiptPhotoUrl && (
                    <button
                      type="button"
                      onClick={() => {
                        triggerAndroidHaptic('tap');
                        setReceiptPhotoUrl(undefined);
                        setReceiptPhotoName(undefined);
                        setHasReceipt(false);
                      }}
                      aria-label="Quitar foto del ticket"
                      className="press-spring min-w-[48px] min-h-[56px] rounded-2xl ui-surface-muted text-[#B83B1F] dark:text-[#FFA28B] flex items-center justify-center shrink-0 cursor-pointer"
                    >
                      <Trash2 className="w-5 h-5" />
                    </button>
                  )}
                </div>

                {receiptPhotoUrl ? (
                  <div className="relative rounded-2xl overflow-hidden border border-[#1E3A8A]/20 dark:border-[#93C5FD]/25 bg-black/5">
                    <img
                      src={receiptPhotoUrl}
                      alt="Vista previa del ticket escaneado"
                      className="w-full h-36 object-cover"
                    />
                    <span className="absolute bottom-2 left-2 px-2.5 py-1 rounded-xl bg-[#0B1526]/75 text-white type-label inline-flex items-center gap-1.5 backdrop-blur-md">
                      <Check className="w-3.5 h-3.5 text-[#93C5FD]" />
                      <span>Ticket adjunto listo</span>
                    </span>
                  </div>
                ) : (
                  <button
                    type="button"
                    onClick={() => {
                      triggerAndroidHaptic('tap');
                      setHasReceipt((prev) => !prev);
                    }}
                    className="press-spring w-full min-h-[42px] px-3.5 rounded-xl ui-surface-muted flex items-center justify-between gap-2 type-label text-[#374151] dark:text-[#D5DFEC] cursor-pointer"
                  >
                    <span>
                      {hasReceipt
                        ? 'Marcado con comprobante digital'
                        : 'Sin foto de comprobante por ahora'}
                    </span>
                    <span className="font-bold text-[#1E3A8A] dark:text-[#93C5FD]">
                      {hasReceipt ? 'Quitar' : 'Marcar'}
                    </span>
                  </button>
                )}
              </div>

              {/* Relevium explicit pre-confirmation clarity box */}
              <div className="ui-card space-y-1.5">
                <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  Resumen antes de registrar
                </div>
                <div className="type-body-sm text-[#1F2933] dark:text-[#F4F1EA]">
                  <strong>{concept.trim()}</strong> ·{' '}
                  <strong className="tabular-nums">{formatMxn(parsedAmount)}</strong> ({category})
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#C8D6E8]">
                  Pagó {payerName} · Quedará como{' '}
                  <strong className="text-[#92400E] dark:text-[#FCD34D]">
                    pendiente de liquidación
                  </strong>{' '}
                  con {formatMxn(halfAmount)} a cargo de {counterpartyName}.
                </div>
              </div>

              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setStep(1)}
                  className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} shrink-0 type-body-sm`}
                >
                  <ArrowLeft className="w-4 h-4 shrink-0" />
                  <span>Atrás</span>
                </button>
                <button
                  type="submit"
                  className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} flex-1 type-body`}
                >
                  Registrar gasto
                </button>
              </div>
            </motion.div>
          )}
        </form>
      )}
    </DraggableBottomSheet>
  );
}
