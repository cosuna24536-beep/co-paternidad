import {
  AlertTriangle,
  BellRing,
  Check,
  CheckCircle2,
  ChevronDown,
  Clock,
  Filter,
  GraduationCap,
  Image as ImageIcon,
  MessageSquareShare,
  Pencil,
  Plus,
  Receipt,
  RotateCcw,
  Search,
  Shirt,
  Stethoscope,
  Trash2,
  Trophy,
  X,
  type LucideIcon,
} from 'lucide-react';
import {
  AnimatePresence,
  LayoutGroup,
  motion,
  useScroll,
  useSpring,
  useTransform,
  type Variants,
} from 'motion/react';
import { useEffect, useRef, useState } from 'react';
import {
  LiquidContextMenu,
  PullToRefreshContainer,
  SwipeActionRow,
  useLongPress,
  type ContextMenuItem,
} from '../components/AndroidMobilePrimitives';
import type { NavBarStyle } from '../components/BottomNav';
import { ChildFilterTabs } from '../components/ChildFilterTabs';
import {
  AnimatedInlineCheck,
  CountUpMxn,
  DraggableBottomSheet,
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  EmptyStateCard,
  HapticButton,
  MOTION_TOKENS,
  REDUCED_FADE_TRANSITION,
  SPRING_NAV,
  SPRING_SHARED,
  SPRING_SHEET,
  SPRING_SOFT,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import { CHILDREN, formatMxn } from '../data/mockData';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type {
  ChildFilter,
  Expense,
  ExpenseCategory,
  ExpenseStatus,
  SettlementRecord,
} from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import { computeAdjustedBalance } from '../utils/financialHealth';

interface ExpensesScreenProps {
  expenses: Expense[];
  settlements: SettlementRecord[];
  partialPaidMxn: number;
  isSettleOpen?: boolean;
  navStyle?: NavBarStyle;
  onOpenAddExpense: () => void;
  onOpenSettle: () => void;
  onOpenPartialSettle: () => void;
  onResetPartialPayment: () => void;
  onApproveExpense?: (id: string) => void;
  onRejectExpense: (id: string, reason: string) => void;
  onRestoreExpense: (id: string) => void;
  onDeleteExpense?: (id: string) => void;
  onSendPaymentReminder: (amountMxn: number) => void;
  onOpenWhatsAppShare?: (mode: 'balance' | 'semana') => void;
  onRefresh?: () => void;
}

const CATEGORY_ICON: Record<string, LucideIcon> = {
  Colegiatura: GraduationCap,
  Útiles: Pencil,
  Doctor: Stethoscope,
  Ropa: Shirt,
  Actividades: Trophy,
  Otros: Receipt,
};

const CATEGORY_DESCRIPTION: Record<string, string> = {
  Colegiatura: 'Educación, inscripción y mensualidad escolar',
  Útiles: 'Material escolar, libros y papelería',
  Doctor: 'Consultas médicas, estudios y medicamentos',
  Ropa: 'Uniformes, calzado y ropa de temporada',
  Actividades: 'Deportes, talleres y clases extracurriculares',
  Otros: 'Gasto compartido extraordinario',
};

const REJECTION_REASONS = [
  'El monto no coincide con el ticket adjunto',
  'Falta acordar si entra en el reparto 50/50',
  'Posible gasto duplicado en el mes',
];

const REDUCED_LIST_VARIANTS: Variants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: REDUCED_FADE_TRANSITION,
  },
};

const EXPENSES_LIST_VARIANTS: Variants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: {
      staggerChildren: 0.08,
    },
  },
};

const EXPENSE_GROUP_VARIANTS: Variants = {
  hidden: { opacity: 0, y: 10 },
  visible: {
    opacity: 1,
    y: 0,
    transition: {
      duration: MOTION_TOKENS.durations.screen,
      ease: EASE_OUT_SOFT,
      staggerChildren: 0.08,
    },
  },
};

const EXPENSE_CARD_ITEM_VARIANTS: Variants = {
  hidden: { opacity: 0, y: 16 },
  visible: {
    opacity: 1,
    y: 0,
    transition: SPRING_SOFT,
  },
};

export function ExpensesScreen({
  expenses,
  settlements,
  partialPaidMxn,
  isSettleOpen = false,
  navStyle = 'split',
  onOpenAddExpense,
  onOpenSettle,
  onOpenPartialSettle,
  onResetPartialPayment,
  onApproveExpense,
  onRejectExpense,
  onRestoreExpense,
  onDeleteExpense,
  onSendPaymentReminder,
  onOpenWhatsAppShare,
  onRefresh,
}: ExpensesScreenProps) {
  const [childFilter, setChildFilter] = useState<ChildFilter>('todos');
  const [statusFilter, setStatusFilter] = useState<'todos' | ExpenseStatus>('todos');
  const [searchQuery, setSearchQuery] = useState<string>('');
  const [isFilterSheetOpen, setIsFilterSheetOpen] = useState<boolean>(false);
  const [expandedExpenseId, setExpandedExpenseId] = useState<string | null>(null);
  const [receiptExpense, setReceiptExpense] = useState<Expense | null>(null);
  const [rejectTarget, setRejectTarget] = useState<Expense | null>(null);
  const [rejectReason, setRejectReason] = useState<string>(REJECTION_REASONS[0]);
  const [contextExpense, setContextExpense] = useState<Expense | null>(null);
  const reduced = usePrefersReducedMotion();
  const containerRef = useRef<HTMLDivElement>(null);

  const { bindLongPress, consumeLongPressFired } = useLongPress<Expense>((exp) => {
    setContextExpense(exp);
  }, 480);

  const { scrollY, scrollYProgress } = useScroll({
    target: containerRef,
    offset: ['start start', 'end end'],
  });
  const smoothScrollProgress = useSpring(scrollYProgress, {
    stiffness: 280,
    damping: 32,
    mass: 0.35,
  });
  const headerOpacity = useTransform(scrollY, [0, 160], [1, 0.84]);
  const headerY = useTransform(scrollY, [0, 160], [0, -6]);

  useEffect(() => {
    if (!receiptExpense && !rejectTarget) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        setReceiptExpense(null);
        setRejectTarget(null);
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [receiptExpense, rejectTarget]);

  const balance = computeAdjustedBalance(expenses, partialPaidMxn, childFilter);
  const fullBalance = computeAdjustedBalance(expenses, partialPaidMxn, 'todos');

  const childScopedExpenses = expenses.filter(
    (exp) => childFilter === 'todos' || exp.child === childFilter || exp.child === 'todos'
  );
  const activeScopedExpenses = childScopedExpenses.filter((exp) => exp.status !== 'rechazado');
  const rejectedCount = expenses.filter((exp) => exp.status === 'rechazado').length;

  let totalSpent = 0;
  let totalMamaPaid = 0;
  let totalPapaPaid = 0;
  for (const exp of activeScopedExpenses) {
    const weight = childFilter !== 'todos' && exp.child === 'todos' ? 0.5 : 1;
    const weighted = exp.amountMxn * weight;
    totalSpent += weighted;
    if (exp.paidBy === 'mama') {
      totalMamaPaid += weighted;
    } else {
      totalPapaPaid += weighted;
    }
  }
  const mamaSharePct = totalSpent > 0 ? Math.round((totalMamaPaid / totalSpent) * 100) : 50;
  const papaSharePct = totalSpent > 0 ? 100 - mamaSharePct : 50;

  const normalizedQuery = searchQuery.trim().toLowerCase();
  const filteredExpenses = childScopedExpenses.filter((exp) => {
    if (statusFilter !== 'todos' && exp.status !== statusFilter) return false;
    if (!normalizedQuery) return true;
    return (
      exp.concept.toLowerCase().includes(normalizedQuery) ||
      exp.category.toLowerCase().includes(normalizedQuery) ||
      (exp.receiptNote ?? '').toLowerCase().includes(normalizedQuery)
    );
  });

  const groupedByStatusAndCategory = (['rechazado', 'pendiente', 'liquidado'] as const)
    .map((status) => {
      const statusItems = filteredExpenses.filter((exp) => exp.status === status);
      const statusSubtotal = statusItems.reduce((sum, e) => sum + e.amountMxn, 0);

      const byCatMap = new Map<ExpenseCategory, Expense[]>();
      for (const exp of statusItems) {
        const list = byCatMap.get(exp.category) ?? [];
        list.push(exp);
        byCatMap.set(exp.category, list);
      }

      const categories = Array.from(byCatMap.entries())
        .map(([category, items]) => ({
          category,
          items,
          subtotal: items.reduce((sum, e) => sum + e.amountMxn, 0),
        }))
        .sort((a, b) => b.subtotal - a.subtotal);

      return {
        status,
        label:
          status === 'rechazado'
            ? 'Rechazados · En aclaración'
            : status === 'pendiente'
              ? 'Pendientes por liquidar'
              : 'Liquidados y confirmados',
        count: statusItems.length,
        subtotal: statusSubtotal,
        categories,
      };
    })
    .filter((group) => group.count > 0);

  const isAllSettledEmpty =
    filteredExpenses.length === 0 &&
    (statusFilter === 'pendiente' || fullBalance.pendingCount === 0);

  const statusTabs: { id: 'todos' | ExpenseStatus; label: string }[] =
    rejectedCount > 0
      ? [
          { id: 'todos', label: 'Todos' },
          { id: 'pendiente', label: 'Pendientes' },
          { id: 'liquidado', label: 'Liquidados' },
          { id: 'rechazado', label: `Rechazados (${rejectedCount})` },
        ]
      : [
          { id: 'todos', label: 'Todos' },
          { id: 'pendiente', label: 'Pendientes' },
          { id: 'liquidado', label: 'Liquidados' },
        ];

  const handleConfirmReject = () => {
    if (!rejectTarget) return;
    onRejectExpense(rejectTarget.id, rejectReason);
    setRejectTarget(null);
    setRejectReason(REJECTION_REASONS[0]);
  };

  const isFloatingBubbleNav = navStyle === 'floating-bubble';
  const isCompactEdgeNav = navStyle === 'compact-edge';
  const hasActiveFilter =
    childFilter !== 'todos' || statusFilter !== 'todos' || normalizedQuery.length > 0;
  const activeFilterSummary = [
    childFilter === 'todos' ? 'Todos' : CHILDREN[childFilter].name,
    statusFilter === 'todos'
      ? 'Todos los estados'
      : statusFilter === 'pendiente'
        ? 'Pendientes'
        : statusFilter === 'liquidado'
          ? 'Liquidados'
          : 'Rechazados',
    ...(normalizedQuery ? [`"${searchQuery.trim()}"`] : []),
  ].join(' · ');

  const expenseContextItems: ContextMenuItem[] = contextExpense
    ? [
        {
          id: 'receipt',
          label: contextExpense.hasReceipt ? 'Ver ticket / comprobante' : 'Ver detalle completo',
          subtitle: 'Abrir hoja expandible',
          Icon: ImageIcon,
          tone: 'primary',
          onSelect: () => setReceiptExpense(contextExpense),
        },
        ...(contextExpense.status !== 'liquidado' && onApproveExpense
          ? [
              {
                id: 'approve',
                label: 'Aprobar y marcar pagado',
                subtitle: 'Confirmar reparto 50/50 con opción Deshacer',
                Icon: Check,
                tone: 'primary' as const,
                onSelect: () => onApproveExpense(contextExpense.id),
              },
            ]
          : []),
        ...(contextExpense.status === 'pendiente'
          ? [
              {
                id: 'clarify',
                label: 'Aclarar o rechazar gasto',
                subtitle: 'Excluir temporalmente del saldo',
                Icon: AlertTriangle,
                tone: 'danger' as const,
                onSelect: () => {
                  setRejectTarget(contextExpense);
                  setRejectReason(REJECTION_REASONS[0]);
                },
              },
            ]
          : []),
        {
          id: 'reminder',
          label: 'Enviar recordatorio por Mensajes',
          subtitle: `50%: ${formatMxn(contextExpense.amountMxn / 2)}`,
          Icon: BellRing,
          onSelect: () => onSendPaymentReminder(Math.round(contextExpense.amountMxn / 2)),
        },
        ...(onOpenWhatsAppShare
          ? [
              {
                id: 'whatsapp',
                label: 'Compartir balance por WhatsApp',
                subtitle: 'Resumen limpio y neutral en 1 toque',
                Icon: MessageSquareShare,
                onSelect: () => onOpenWhatsAppShare('balance'),
              },
            ]
          : []),
      ]
    : [];

  return (
    <PullToRefreshContainer
      onRefresh={() => onRefresh?.()}
      refreshLabel="Actualizando gastos..."
    >
    <div
      ref={containerRef}
      className={
        isCompactEdgeNav
          ? 'pb-[160px]'
          : isFloatingBubbleNav
            ? 'pb-[276px]'
            : 'pb-[264px]'
      }
    >
      <motion.div
        style={reduced ? undefined : { opacity: headerOpacity, y: headerY }}
        className="sticky top-0 z-20 will-change-transform"
      >
        <ScreenHeader
          title="Gastos 50/50"
          subtitle="Desliza tarjetas · Mantén presionado"
          scrollLinked
          showProgressBar={false}
          rightSlot={
            <div className="flex items-center gap-1.5">
              {onOpenWhatsAppShare && (
                <button
                  type="button"
                  onClick={() => {
                    triggerAndroidHaptic('tap');
                    onOpenWhatsAppShare('balance');
                  }}
                  aria-label="Compartir balance por WhatsApp"
                  className="press-spring min-w-[44px] min-h-[44px] rounded-2xl ui-glass-btn-secondary flex items-center justify-center text-[#1E3A8A] dark:text-[#93C5FD] cursor-pointer"
                >
                  <MessageSquareShare className="w-4 h-4" />
                </button>
              )}
              <button
                type="button"
                onClick={() => {
                  triggerAndroidHaptic('tap');
                  onOpenAddExpense();
                }}
                className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} type-body-sm`}
              >
                <Plus className="w-4 h-4" />
                <span>Nuevo</span>
              </button>
            </div>
          }
        />
      </motion.div>

      <div className="px-4 pt-4 space-y-6">
        {/* Zenvest + Relevium Calm Balance Hero Card — Shared Element from Inicio */}
        <motion.section
          layout={!reduced}
          layoutId={reduced ? undefined : 'balance-card-container'}
          transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
          style={{ borderRadius: 24 }}
          className="ui-glass-hero text-white p-4 space-y-4"
        >
          <div className="space-y-1.5">
            <div className="type-label text-[#DCEBFE]">
              {childFilter === 'todos'
                ? 'Gasto total de noviembre · Reparto 50/50'
                : `Gasto total · ${CHILDREN[childFilter].name} · Reparto 50/50`}
            </div>
            <div className="type-display tabular-nums text-white">
              <CountUpMxn value={totalSpent} />
            </div>

            {/* Shared-element balance summary block → morphs smoothly into SettleModal */}
            <motion.div
              layout={!reduced ? 'position' : false}
              layoutId={
                !reduced && !isSettleOpen ? 'shared-balance-settle' : undefined
              }
              transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
              className="rounded-xl bg-white/14 border border-white/18 p-3 space-y-1.5 mt-2"
            >
                <div className="type-body-sm text-white flex items-center justify-between gap-2 flex-wrap">
                  <span>
                    {balance.netForMama > 0 ? (
                      <>
                        Saldo 50/50:{' '}
                        <strong className="tabular-nums">
                          +<CountUpMxn value={balance.netForMama} />
                        </strong>{' '}
                        por recibir
                      </>
                    ) : balance.netForMama < 0 ? (
                      <>
                        Saldo 50/50:{' '}
                        <strong className="tabular-nums">
                          -<CountUpMxn value={balance.netForMama} />
                        </strong>{' '}
                        por pagar
                      </>
                    ) : (
                      'Saldo 50/50: al corriente · $0 MXN'
                    )}
                  </span>
                  {balance.netForMama === 0 ? (
                    <span className="inline-flex items-center gap-1 type-label text-[#DCEBFE]">
                      <CheckCircle2 className="w-3.5 h-3.5 shrink-0" />
                      <span>Confirmado</span>
                    </span>
                  ) : (
                    <span className="inline-flex items-center gap-1 type-label text-[#FDE68A]">
                      <Clock className="w-3.5 h-3.5 shrink-0" />
                      <span>Por confirmar</span>
                    </span>
                  )}
                </div>
                <div className="type-label text-white/85">
                  {balance.netForMama > 0
                    ? `Quién paga: Carlos transfiere a Mariana · Corte al 22 nov 2026`
                    : balance.netForMama < 0
                      ? `Quién paga: Mariana transfiere a Carlos · Corte al 22 nov 2026`
                      : `Todas las liquidaciones confirmadas con check ✓`}
                </div>
              </motion.div>
            </div>

            {/* Calm contribution split bar (Mariana vs Carlos) */}
            <div className="space-y-2.5">
              <div
                className="h-2 rounded-full overflow-hidden flex bg-white/15"
                aria-label={`Aportación total: Mariana ${mamaSharePct}%, Carlos ${papaSharePct}%`}
              >
                <motion.div
                  initial={reduced ? false : { scaleX: 0 }}
                  animate={{ scaleX: 1 }}
                  transition={{ duration: reduced ? 0 : 0.65, ease: EASE_EMPHATIC }}
                  style={{ width: `${mamaSharePct}%`, transformOrigin: 'left center' }}
                  className="h-full bg-[#DCEBFE]"
                />
                <motion.div
                  initial={reduced ? false : { scaleX: 0 }}
                  animate={{ scaleX: 1 }}
                  transition={{
                    duration: reduced ? 0 : 0.65,
                    delay: reduced ? 0 : 0.08,
                    ease: EASE_EMPHATIC,
                  }}
                  style={{ width: `${papaSharePct}%`, transformOrigin: 'right center' }}
                  className="h-full bg-[#FFA28B]"
                />
              </div>

              <motion.div
                layout={!reduced}
                layoutId={reduced ? undefined : 'balance-breakdown-grid'}
                transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
                className="grid grid-cols-2 gap-3"
              >
                <div className="rounded-xl bg-white/14 border border-white/16 p-3.5">
                  <div className="type-label text-white/85 flex items-center justify-between gap-1">
                    <span>Mariana</span>
                    <span className="tabular-nums">{mamaSharePct}%</span>
                  </div>
                  <div className="type-card font-bold tabular-nums mt-1 text-white">
                    <CountUpMxn value={totalMamaPaid} />
                  </div>
                </div>
                <div className="rounded-xl bg-white/14 border border-white/16 p-3.5">
                  <div className="type-label text-white/85 flex items-center justify-between gap-1">
                    <span>Carlos</span>
                    <span className="tabular-nums">{papaSharePct}%</span>
                  </div>
                  <div className="type-card font-bold tabular-nums mt-1 text-white">
                    <CountUpMxn value={totalPapaPaid} />
                  </div>
                </div>
              </motion.div>
            </div>

            <div className="space-y-2">
              <motion.div
                layout={!reduced ? 'position' : false}
                layoutId={reduced ? undefined : 'balance-settle-cta'}
                transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
              >
                <HapticButton
                  type="button"
                  settleTone="surface"
                  onClick={onOpenSettle}
                  disabled={fullBalance.pendingCount === 0}
                  className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonHero} w-full type-body`}
                >
                  {fullBalance.pendingCount > 0
                    ? fullBalance.partialAppliedMxn > 0
                      ? `Liquidar resto (${formatMxn(fullBalance.netForMama)})`
                      : 'Liquidar gastos pendientes'
                    : 'Sin saldo pendiente'}
                </HapticButton>
              </motion.div>

              {fullBalance.pendingCount > 0 && Math.abs(fullBalance.netForMama) > 1 && (
                <button
                  type="button"
                  onClick={onOpenPartialSettle}
                  className={`${UI_CONTROL_CLASSES.buttonSm} w-full text-white/95 hover:bg-white/12 type-body-sm font-semibold`}
                >
                  Registrar pago parcial
                </button>
              )}
            </div>
        </motion.section>

        {/* Prototype Flow Exception State: Pago parcial registrado */}
        {partialPaidMxn > 0 && fullBalance.pendingCount > 0 && (
          <StaggerItem index={1} tier="primary">
            <section
              role="status"
              aria-label="Pago parcial registrado"
              className="ui-card border-[#D97706]/30 dark:border-[#FCD34D]/30 space-y-3"
            >
              <div className="flex items-start justify-between gap-2 flex-wrap">
                <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD]">
                  <CheckCircle2 className="w-5 h-5 shrink-0" />
                  <h2 className="type-card">Pago parcial registrado</h2>
                </div>
                <span className="ui-chip-sm ui-surface-amber type-label">
                  Resto pendiente
                </span>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div className="ui-surface-muted p-3">
                  <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                    Abonado confirmado ✓
                  </div>
                  <div className="type-card font-bold text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums mt-0.5">
                    {formatMxn(fullBalance.partialAppliedMxn)}
                  </div>
                </div>
                <div className="ui-surface-muted p-3">
                  <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                    Resto por cubrir
                  </div>
                  <div className="type-card font-bold text-[#92400E] dark:text-[#FCD34D] tabular-nums mt-0.5">
                    {formatMxn(fullBalance.netForMama)}
                  </div>
                </div>
              </div>

              <p className="type-body-sm text-[#465363] dark:text-[#C8D6E8]">
                Sobre el saldo original de {formatMxn(fullBalance.rawNetForMama)}, Carlos ya
                abonó {formatMxn(fullBalance.partialAppliedMxn)} y restan{' '}
                <strong className="text-[#1F2933] dark:text-[#F4F1EA]">
                  {formatMxn(fullBalance.netForMama)}
                </strong>{' '}
                por liquidar.
              </p>

              <div className="flex items-center gap-2 flex-wrap">
                <button
                  type="button"
                  onClick={onOpenSettle}
                  className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} flex-1 type-body-sm`}
                >
                  Liquidar resto
                </button>
                <button
                  type="button"
                  onClick={onResetPartialPayment}
                  className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonMuted} flex-1 type-body-sm`}
                >
                  <RotateCcw className="w-4 h-4 shrink-0" />
                  <span>Restaurar saldo</span>
                </button>
              </div>
            </section>
          </StaggerItem>
        )}

        {/* Relevium Gentle Payment Reminder (sin inventar fecha de vencimiento) */}
        {fullBalance.netForMama !== 0 && fullBalance.pendingCount > 0 && (
          <StaggerItem index={1} tier="secondary">
            <section
              aria-label="Recordatorio suave de pago"
              className="ui-card space-y-3"
            >
              <div className="flex items-start gap-3">
                <div className="w-10 h-10 rounded-xl bg-[#FEF7E7] dark:bg-[#2A2112] text-[#92400E] dark:text-[#FCD34D] flex items-center justify-center shrink-0">
                  <BellRing className="w-5 h-5" />
                </div>
                <div className="min-w-0 space-y-1">
                  <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                    Recordatorio suave · Sin fecha límite fija
                  </div>
                  <p className="type-body-sm text-[#1F2933] dark:text-[#F4F1EA]">
                    {fullBalance.netForMama > 0
                      ? `Queda pendiente recibir +${formatMxn(fullBalance.netForMama)} de Carlos por ${fullBalance.pendingCount} gastos registrados entre el 5 y el 18 de noviembre.`
                      : `Queda pendiente transferir ${formatMxn(fullBalance.netForMama)} a Carlos por ${fullBalance.pendingCount} gastos pendientes de noviembre.`}
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => onSendPaymentReminder(Math.abs(fullBalance.netForMama))}
                className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} w-full type-body-sm`}
              >
                Enviar recordatorio amable por Mensajes
              </button>
            </section>
          </StaggerItem>
        )}

        {/* Filters grouped closely (Gestalt proximity) */}
        <div className="space-y-2">
          <StaggerItem index={1} tier="subtle">
            <ChildFilterTabs value={childFilter} onChange={setChildFilter} />
          </StaggerItem>

          <StaggerItem index={2} tier="subtle">
            <LayoutGroup id="expenses-status-filter">
              <div
                role="tablist"
                aria-label="Filtrar gastos por estado"
                className="ui-glass-track inline-flex flex-wrap w-full p-1 rounded-2xl gap-1"
              >
                {statusTabs.map((tab) => {
                  const active = statusFilter === tab.id;
                  return (
                    <button
                      key={tab.id}
                      type="button"
                      role="tab"
                      aria-selected={active}
                      onClick={() => setStatusFilter(tab.id)}
                      className={`ui-chip-md press-spring relative flex-1 !px-2 type-body-sm font-semibold transition-colors cursor-pointer ${
                        active
                          ? 'text-white'
                          : 'text-[#374151] dark:text-[#D5DFEC] hover:bg-white/45 dark:hover:bg-white/8'
                      }`}
                    >
                      {active && (
                        <motion.span
                          layoutId="expenses-status-pill"
                          transition={reduced ? { duration: 0 } : SPRING_NAV}
                          aria-hidden="true"
                          className="absolute inset-0 rounded-xl ui-glass-btn-primary"
                        />
                      )}
                      <span className="relative z-10">{tab.label}</span>
                    </button>
                  );
                })}
              </div>
            </LayoutGroup>
          </StaggerItem>
        </div>

        {/* Celebratory banner when viewing Todos and everything has been settled */}
        {fullBalance.pendingCount === 0 && rejectedCount === 0 && statusFilter === 'todos' && (
          <StaggerItem index={2} tier="primary">
            <EmptyStateCard
              variant="settled"
              compact
              title="Todo liquidado"
              description="Todos los gastos compartidos están cerrados. Puedes consultar el historial abajo o registrar uno nuevo."
            />
          </StaggerItem>
        )}

        {/* Expense List — Grouped visibly by Status & Category with organic Motion layout reflow */}
        <LayoutGroup id="expenses-list-layout">
        <motion.section
          key={`${childFilter}-${statusFilter}-${normalizedQuery}`}
          layout={!reduced}
          data-nav-style={navStyle}
          variants={reduced ? REDUCED_LIST_VARIANTS : EXPENSES_LIST_VARIANTS}
          initial="hidden"
          animate="visible"
          transition={reduced ? REDUCED_FADE_TRANSITION : { layout: SPRING_SOFT }}
          className={`expenses-list-container relative space-y-6 ${
            isFloatingBubbleNav ? 'pb-6' : isCompactEdgeNav ? 'pr-1 pb-2' : ''
          }`}
        >
          {/* Thin ocean-blue (#1E3A8A) scroll progress bar pinned to top of .expenses-list-container */}
          <div
            aria-hidden="true"
            className="sticky top-[62px] z-10 py-1.5 px-1 rounded-full bg-[#FFF8F0]/72 dark:bg-[#0B1526]/72 backdrop-blur-md"
          >
            <div className="h-[3px] w-full rounded-full bg-[#1E3A8A]/14 dark:bg-[#93C5FD]/18 overflow-hidden">
              <motion.div
                style={{
                  scaleX: reduced ? scrollYProgress : smoothScrollProgress,
                  transformOrigin: 'left center',
                }}
                className="h-full w-full rounded-full bg-[#1E3A8A] dark:bg-[#93C5FD]"
              />
            </div>
          </div>

          <div className="px-1 flex items-center justify-between gap-2 type-label text-[#465363] dark:text-[#C8D9EF]">
            <span>→ Desliza derecha: Aprobar</span>
            <span>← Izquierda: Aclarar</span>
          </div>

          {filteredExpenses.length === 0 ? (
            <StaggerItem index={2} tier="primary">
              {isAllSettledEmpty && !normalizedQuery ? (
                <EmptyStateCard
                  variant="settled"
                  title="¡Todo liquidado!"
                  description="No quedan gastos pendientes por cerrar en este momento. Cuando surja un nuevo gasto, regístralo aquí."
                  actionLabel="Registrar gasto nuevo"
                  onAction={onOpenAddExpense}
                />
              ) : (
                <EmptyStateCard
                  variant="expenses"
                  title="Sin gastos en esta vista"
                  description="No encontramos movimientos con este filtro o búsqueda. Prueba limpiando los filtros."
                  actionLabel="Ver todos los gastos"
                  onAction={() => {
                    setChildFilter('todos');
                    setStatusFilter('todos');
                    setSearchQuery('');
                  }}
                />
              )}
            </StaggerItem>
          ) : (
            groupedByStatusAndCategory.map((statusGroup) => (
              <motion.div
                key={statusGroup.status}
                layout={!reduced}
                variants={reduced ? REDUCED_LIST_VARIANTS : EXPENSE_GROUP_VARIANTS}
                transition={reduced ? REDUCED_FADE_TRANSITION : { layout: SPRING_SHARED }}
                className="space-y-4"
              >
                {/* Visible Status Group Header */}
                <motion.div
                  layout={!reduced ? 'position' : false}
                  className="flex items-baseline justify-between gap-2 pb-2 border-b border-[#1E3A8A]/12 dark:border-[#93C5FD]/16"
                >
                  <div className="min-w-0">
                    <h2
                      className={`type-section ${
                        statusGroup.status === 'rechazado'
                          ? 'text-[#B83B1F] dark:text-[#FFA28B]'
                          : 'text-[#1E3A8A] dark:text-[#93C5FD]'
                      }`}
                    >
                      {statusGroup.label}
                    </h2>
                    <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums mt-0.5">
                      {statusGroup.count}{' '}
                      {statusGroup.count === 1 ? 'movimiento' : 'movimientos'}
                      {statusGroup.status === 'rechazado'
                        ? ' · excluidos temporalmente del saldo'
                        : ''}
                    </div>
                  </div>
                  <span className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums shrink-0">
                    {formatMxn(statusGroup.subtotal)}
                  </span>
                </motion.div>

                {/* Visible Category Subgroups inside each status */}
                <motion.div
                  layout={!reduced}
                  transition={reduced ? REDUCED_FADE_TRANSITION : { layout: SPRING_SHARED }}
                  className="space-y-4"
                >
                  {statusGroup.categories.map((catGroup) => {
                    const CategoryIcon = CATEGORY_ICON[catGroup.category] ?? Receipt;
                    return (
                      <motion.div
                        key={`${statusGroup.status}-${catGroup.category}`}
                        layout={!reduced}
                        variants={reduced ? REDUCED_LIST_VARIANTS : EXPENSE_GROUP_VARIANTS}
                        transition={reduced ? REDUCED_FADE_TRANSITION : { layout: SPRING_SHARED }}
                        className="space-y-2"
                      >
                        <motion.div
                          layout={!reduced ? 'position' : false}
                          className="flex items-center justify-between gap-2 px-1"
                        >
                          <div className="flex items-center gap-2 type-label text-[#465363] dark:text-[#B8C9DF]">
                            <CategoryIcon className="w-3.5 h-3.5 shrink-0 text-[#1E3A8A] dark:text-[#93C5FD]" />
                            <span>{catGroup.category}</span>
                          </div>
                          <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums">
                            {formatMxn(catGroup.subtotal)}
                          </span>
                        </motion.div>

                        <motion.div
                          layout={!reduced}
                          transition={reduced ? REDUCED_FADE_TRANSITION : { layout: SPRING_SHARED }}
                          className="space-y-2.5"
                        >
                          {catGroup.items.map((exp) => {
                            const counterpart =
                              exp.paidBy === 'mama' ? 'Carlos' : 'Mariana';
                            const isExpanded = expandedExpenseId === exp.id;
                            const toggleExpanded = () => {
                              if (consumeLongPressFired()) return;
                              triggerAndroidHaptic('tap');
                              setExpandedExpenseId((prev) =>
                                prev === exp.id ? null : exp.id
                              );
                            };
                            const categoryDesc =
                              CATEGORY_DESCRIPTION[exp.category] ??
                              'Gasto compartido registrado';
                            return (
                              <motion.div
                                key={exp.id}
                                layout={!reduced}
                                variants={
                                  reduced ? REDUCED_LIST_VARIANTS : EXPENSE_CARD_ITEM_VARIANTS
                                }
                                transition={
                                  reduced ? REDUCED_FADE_TRANSITION : { layout: SPRING_SHARED }
                                }
                              >
                                <SwipeActionRow
                                  borderRadiusClass="rounded-[24px]"
                                  rightSwipeAction={
                                    exp.status !== 'liquidado' && onApproveExpense
                                      ? {
                                          label: 'Aprobar / Pagado',
                                          Icon: Check,
                                          tone: 'blue',
                                          onTrigger: () => onApproveExpense(exp.id),
                                        }
                                      : undefined
                                  }
                                  leftSwipeAction={
                                    exp.status === 'pendiente'
                                      ? {
                                          label: 'Aclarar',
                                          Icon: AlertTriangle,
                                          tone: 'coral',
                                          onTrigger: () => {
                                            setRejectTarget(exp);
                                            setRejectReason(REJECTION_REASONS[0]);
                                          },
                                        }
                                      : undefined
                                  }
                                >
                                  <motion.article
                                    layout={!reduced}
                                    layoutId={
                                      !reduced && receiptExpense?.id !== exp.id
                                        ? `expense-card-${exp.id}`
                                        : undefined
                                    }
                                    transition={
                                      reduced
                                        ? REDUCED_FADE_TRANSITION
                                        : {
                                            layout: SPRING_SHARED,
                                            scale: SPRING_SOFT,
                                            y: SPRING_SOFT,
                                          }
                                    }
                                    onClick={toggleExpanded}
                                    {...bindLongPress(exp)}
                                    style={{ borderRadius: 24 }}
                                    className={`expense-card-item ui-card space-y-3 cursor-pointer overflow-hidden ${
                                      exp.status === 'rechazado'
                                        ? '!border-[#FF6B4A]/40 dark:!border-[#FFA28B]/35'
                                        : isExpanded
                                          ? '!border-[#1D4ED8]/38 dark:!border-[#93C5FD]/48'
                                          : ''
                                    }`}
                                  >
                                    <motion.button
                                      layout={!reduced ? 'position' : false}
                                      type="button"
                                      onClick={(e) => {
                                        e.stopPropagation();
                                        toggleExpanded();
                                      }}
                                      aria-expanded={isExpanded}
                                      aria-label={`${isExpanded ? 'Contraer' : 'Expandir'} detalles de ${exp.concept}`}
                                      className="w-full text-left flex items-start justify-between gap-4 cursor-pointer rounded-xl focus-visible:outline-2 focus-visible:outline-[#1E3A8A] dark:focus-visible:outline-[#93C5FD]"
                                    >
                                    <div className="flex items-start gap-3 min-w-0">
                                      <motion.div
                                        layout={!reduced ? 'position' : false}
                                        layoutId={
                                          !reduced && receiptExpense?.id !== exp.id
                                            ? `expense-icon-${exp.id}`
                                            : undefined
                                        }
                                        transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
                                        className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0"
                                      >
                                        <CategoryIcon className="w-5 h-5" />
                                      </motion.div>
                                      <div className="min-w-0">
                                        <motion.h3
                                          layout={!reduced ? 'position' : false}
                                          layoutId={
                                            !reduced && receiptExpense?.id !== exp.id
                                              ? `expense-concept-${exp.id}`
                                              : undefined
                                          }
                                          transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
                                          className="type-card text-[#1F2933] dark:text-[#F4F1EA]"
                                        >
                                          {exp.concept}
                                        </motion.h3>
                                        <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-0.5">
                                          {exp.child === 'todos'
                                            ? 'Sofía y Mateo'
                                            : CHILDREN[exp.child].name}{' '}
                                          · {exp.dateLabel}
                                        </div>
                                        <div className="type-label text-[#374151] dark:text-[#D5DFEC] mt-1">
                                          Pagó{' '}
                                          {exp.paidBy === 'mama'
                                            ? 'Mariana (Mamá)'
                                            : 'Carlos (Papá)'}
                                        </div>
                                      </div>
                                    </div>

                                    <div className="text-right shrink-0 flex flex-col items-end">
                                      <motion.div
                                        layout={!reduced ? 'position' : false}
                                        layoutId={
                                          !reduced && receiptExpense?.id !== exp.id
                                            ? `expense-amount-${exp.id}`
                                            : undefined
                                        }
                                        transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
                                        className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums"
                                      >
                                        {formatMxn(exp.amountMxn)}
                                      </motion.div>
                                      <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums mt-0.5">
                                        50%: {formatMxn(exp.amountMxn / 2)}
                                      </div>
                                      <span className="inline-flex items-center gap-1 mt-1.5 text-[0.72rem] font-semibold text-[#1E3A8A] dark:text-[#93C5FD]">
                                        <span>{isExpanded ? 'Ocultar' : 'Detalles'}</span>
                                        <ChevronDown
                                          aria-hidden="true"
                                          className={`w-3.5 h-3.5 ${
                                            reduced ? '' : 'transition-transform duration-200'
                                          } ${isExpanded ? 'rotate-180' : ''}`}
                                        />
                                      </span>
                                    </div>
                                  </motion.button>

                                  {/* Inline expandable category & motive details driven purely by Motion layout reflow */}
                                  <AnimatePresence initial={false}>
                                    {isExpanded && (
                                      <motion.div
                                        key={`expense-expanded-${exp.id}`}
                                        layout={!reduced ? 'position' : false}
                                        initial={
                                          reduced ? { opacity: 0 } : { opacity: 0, y: -6 }
                                        }
                                        animate={{ opacity: 1, y: 0 }}
                                        exit={
                                          reduced ? { opacity: 0 } : { opacity: 0, y: -4 }
                                        }
                                        transition={
                                          reduced
                                            ? REDUCED_FADE_TRANSITION
                                            : {
                                                layout: SPRING_SHARED,
                                                y: SPRING_SOFT,
                                                opacity: {
                                                  duration: 0.22,
                                                  ease: EASE_OUT_SOFT,
                                                },
                                              }
                                        }
                                      >
                                        <div className="ui-surface-muted p-3.5 space-y-3">
                                          <div className="flex items-start justify-between gap-3">
                                            <div className="space-y-0.5 min-w-0">
                                              <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                                                Categoría
                                              </div>
                                              <div className="type-body-sm text-[#374151] dark:text-[#D5DFEC]">
                                                {categoryDesc}
                                              </div>
                                            </div>
                                            <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-xl bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#BFDBFE] type-label shrink-0">
                                              <CategoryIcon className="w-3.5 h-3.5 shrink-0" />
                                              <span>{exp.category}</span>
                                            </span>
                                          </div>

                                          <div className="space-y-0.5 pt-2.5 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14">
                                            <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                                              Motivo del gasto y comprobante
                                            </div>
                                            <p className="type-body-sm text-[#1F2933] dark:text-[#F4F1EA]">
                                              {exp.receiptNote ?? exp.concept}
                                            </p>
                                          </div>

                                          <div className="flex items-center justify-between gap-2 pt-2.5 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                                            <span>Reparto acordado 50/50</span>
                                            <span className="font-semibold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums">
                                              {formatMxn(exp.amountMxn / 2)} cada uno
                                            </span>
                                          </div>
                                        </div>
                                      </motion.div>
                                    )}
                                  </AnimatePresence>

                                  {/* Relevium explicit confirmation / exception row */}
                                  <motion.div
                                    layout={!reduced ? 'position' : false}
                                    transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
                                    className="pt-2.5 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 flex items-center justify-between gap-2 flex-wrap"
                                  >
                                    {exp.status === 'liquidado' && (
                                      <div className="inline-flex items-center gap-1.5 type-label text-[#1E3A8A] dark:text-[#93C5FD]">
                                        <CheckCircle2 className="w-4 h-4 shrink-0" />
                                        <span>
                                          Confirmado · Liquidado
                                          {exp.confirmedAt ? ` (${exp.confirmedAt})` : ''}
                                        </span>
                                      </div>
                                    )}

                                    {exp.status === 'pendiente' && (
                                      <div className="inline-flex items-center gap-1.5 type-label text-[#92400E] dark:text-[#FCD34D]">
                                        <Clock className="w-4 h-4 shrink-0" />
                                        <span>
                                          Por confirmar · 50% ({formatMxn(exp.amountMxn / 2)}) a
                                          cargo de {counterpart}
                                        </span>
                                      </div>
                                    )}

                                    {exp.status === 'rechazado' && (
                                      <div className="w-full space-y-2">
                                        <div className="flex items-start gap-2 type-body-sm text-[#B83B1F] dark:text-[#FFA28B]">
                                          <AlertTriangle className="w-4 h-4 shrink-0 mt-0.5" />
                                          <div>
                                            <strong>Rechazado · En aclaración:</strong>{' '}
                                            {exp.rejectionReason ??
                                              'Pendiente de revisar monto o comprobante.'}
                                          </div>
                                        </div>
                                        <button
                                          type="button"
                                          onClick={(e) => {
                                            e.stopPropagation();
                                            onRestoreExpense(exp.id);
                                          }}
                                          className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} w-full type-body-sm`}
                                        >
                                          <RotateCcw className="w-4 h-4 shrink-0" />
                                          <span>Corregir y volver a pendiente</span>
                                        </button>
                                      </div>
                                    )}

                                    {exp.status !== 'rechazado' && (
                                      <div className="flex items-center gap-2 ml-auto">
                                        {exp.status === 'pendiente' && (
                                          <button
                                            type="button"
                                            onClick={(e) => {
                                              e.stopPropagation();
                                              setRejectTarget(exp);
                                              setRejectReason(REJECTION_REASONS[0]);
                                            }}
                                            className={`${UI_CONTROL_CLASSES.buttonSm} ui-surface-muted hover:border-[#B83B1F]/35 text-[#B83B1F] dark:text-[#FFA28B] type-label`}
                                          >
                                            Aclarar / rechazar
                                          </button>
                                        )}
                                        <button
                                          type="button"
                                          onClick={(e) => {
                                            e.stopPropagation();
                                            setReceiptExpense(exp);
                                          }}
                                          aria-label={`Ver detalle y comprobante de ${exp.concept}`}
                                          className={`${UI_CONTROL_CLASSES.buttonSm} ui-surface-muted hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35 text-[#1E3A8A] dark:text-[#93C5FD] type-label`}
                                        >
                                          <ImageIcon className="w-4 h-4" />
                                          <span>{exp.hasReceipt ? 'Foto' : 'Detalle'}</span>
                                        </button>
                                      </div>
                                    )}
                                    </motion.div>
                                  </motion.article>
                                </SwipeActionRow>
                              </motion.div>
                            );
                          })}
                        </motion.div>
                      </motion.div>
                    );
                  })}
                </motion.div>
              </motion.div>
            ))
          )}
        </motion.section>
        </LayoutGroup>

        {/* Settlement History if any — explicit check confirmation */}
        {settlements.length > 0 && (
          <StaggerItem index={3} tier="subtle">
            <section className="space-y-2">
              <h3 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Liquidaciones recientes
              </h3>
              <div className="space-y-2">
                {settlements.map((s) => (
                  <div
                    key={s.id}
                    className="ui-card flex items-start justify-between gap-4"
                  >
                    <div className="flex items-start gap-3 min-w-0">
                      <CheckCircle2 className="w-5 h-5 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0 mt-0.5" />
                      <div className="min-w-0">
                        <div className="type-card text-[#1E3A8A] dark:text-[#A5CEFE]">
                          {s.isPartial
                            ? `Pago parcial confirmado · ${s.method}`
                            : `Liquidación confirmada · ${s.method}`}
                        </div>
                        <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-0.5">
                          {s.dateLabel} ·{' '}
                          {s.isPartial
                            ? `Resto pendiente: ${formatMxn(s.remainingMxn ?? 0)}`
                            : `${s.itemsCount} gastos cerrados`}
                        </div>
                        {s.payerLabel && s.receiverLabel && (
                          <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] mt-0.5">
                            Pagó {s.payerLabel} → {s.receiverLabel}
                          </div>
                        )}
                      </div>
                    </div>
                    <span className="type-card font-bold text-[#1E3A8A] dark:text-[#A5CEFE] tabular-nums shrink-0">
                      {formatMxn(s.amountMxn)}
                    </span>
                  </div>
                ))}
              </div>
            </section>
          </StaggerItem>
        )}
      </div>

      {/* Thumb-Zone Floating Bottom Filter & Search Bar (Android 1-hand reach) */}
      <div className="fixed bottom-[86px] left-1/2 -translate-x-1/2 z-30 w-[calc(100%-2rem)] max-w-[398px] pointer-events-none">
        <div className="pointer-events-auto ui-glass-nav rounded-2xl p-1.5 flex items-center justify-between gap-2">
          <button
            type="button"
            onClick={() => {
              triggerAndroidHaptic('tap');
              setIsFilterSheetOpen(true);
            }}
            className="press-spring flex-1 min-h-[42px] px-3 rounded-xl flex items-center justify-between gap-2 text-left cursor-pointer hover:bg-white/45 dark:hover:bg-white/10"
          >
            <span className="flex items-center gap-2 min-w-0">
              <Search className="w-4 h-4 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0" />
              <span className="type-label text-[#0B1526] dark:text-white truncate">
                {hasActiveFilter ? activeFilterSummary : 'Buscar o filtrar gastos...'}
              </span>
            </span>
            <span
              className={`px-2 py-0.5 rounded-full text-[0.7rem] font-bold shrink-0 ${
                hasActiveFilter
                  ? 'bg-[#1D4ED8] text-white'
                  : 'bg-[#1E3A8A]/10 dark:bg-[#93C5FD]/16 text-[#1E3A8A] dark:text-[#93C5FD]'
              }`}
            >
              <Filter className="w-3 h-3 inline mr-1" />
              {filteredExpenses.length}
            </span>
          </button>
          {hasActiveFilter && (
            <button
              type="button"
              onClick={() => {
                triggerAndroidHaptic('tap');
                setChildFilter('todos');
                setStatusFilter('todos');
                setSearchQuery('');
              }}
              aria-label="Limpiar filtros"
              className="press-spring min-w-[42px] min-h-[42px] rounded-xl ui-surface-muted flex items-center justify-center text-[#1E3A8A] dark:text-[#93C5FD] cursor-pointer"
            >
              <X className="w-4 h-4" />
            </button>
          )}
        </div>
      </div>

      {/* Thumb-Zone Bottom Sheet for Filters & Search (with snap points) */}
      <DraggableBottomSheet
        open={isFilterSheetOpen}
        onClose={() => setIsFilterSheetOpen(false)}
        ariaLabel="Filtros y búsqueda de gastos"
        enableSnapPoints
      >
        <div className="space-y-4">
          <div className="flex items-center justify-between gap-2">
            <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD]">
              <Filter className="w-5 h-5" />
              <h3 className="type-section">Filtrar y buscar gastos</h3>
            </div>
            <button
              type="button"
              onClick={() => setIsFilterSheetOpen(false)}
              aria-label="Cerrar filtros"
              className="press-spring min-w-[44px] min-h-[44px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#C8D9EF] cursor-pointer"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          <label className="block space-y-1.5">
            <span className="block type-label text-[#374151] dark:text-[#D5DFEC]">
              Buscar concepto, categoría o nota
            </span>
            <div className="relative flex items-center">
              <Search className="w-4 h-4 text-[#4E5B6B] dark:text-[#9DB3CE] absolute left-3.5 pointer-events-none" />
              <input
                type="search"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Ej. Colegiatura, Pediatra, Uniformes..."
                className="w-full min-h-[48px] pl-10 pr-4 rounded-2xl ui-glass-input type-body text-[#0B1526] dark:text-white"
              />
            </div>
          </label>

          <div className="space-y-1.5">
            <span className="block type-label text-[#374151] dark:text-[#D5DFEC]">
              Filtrar por hijo
            </span>
            <ChildFilterTabs value={childFilter} onChange={setChildFilter} />
          </div>

          <div className="space-y-1.5">
            <span className="block type-label text-[#374151] dark:text-[#D5DFEC]">
              Estado del gasto
            </span>
            <div className="grid grid-cols-2 gap-2">
              {statusTabs.map((tab) => {
                const active = statusFilter === tab.id;
                return (
                  <button
                    key={`sheet-status-${tab.id}`}
                    type="button"
                    onClick={() => {
                      triggerAndroidHaptic('tap');
                      setStatusFilter(tab.id);
                    }}
                    className={`${UI_CONTROL_CLASSES.chipMd} w-full type-body-sm font-semibold ${
                      active ? 'ui-glass-btn-primary text-white' : 'ui-glass-btn-secondary'
                    }`}
                  >
                    {tab.label}
                  </button>
                );
              })}
            </div>
          </div>

          <div className="flex items-center gap-2 pt-1">
            {hasActiveFilter && (
              <button
                type="button"
                onClick={() => {
                  triggerAndroidHaptic('tap');
                  setChildFilter('todos');
                  setStatusFilter('todos');
                  setSearchQuery('');
                }}
                className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} type-body-sm`}
              >
                Limpiar
              </button>
            )}
            <button
              type="button"
              onClick={() => {
                triggerAndroidHaptic('confirm');
                setIsFilterSheetOpen(false);
              }}
              className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} flex-1 type-body`}
            >
              Ver {filteredExpenses.length}{' '}
              {filteredExpenses.length === 1 ? 'resultado' : 'resultados'}
            </button>
          </div>
        </div>
      </DraggableBottomSheet>

      {/* Long-Press Floating Liquid Glass Context Menu */}
      <LiquidContextMenu
        open={Boolean(contextExpense)}
        title={contextExpense?.concept ?? 'Acciones rápidas'}
        subtitle={
          contextExpense
            ? `${formatMxn(contextExpense.amountMxn)} · 50%: ${formatMxn(contextExpense.amountMxn / 2)}`
            : undefined
        }
        items={expenseContextItems}
        onClose={() => setContextExpense(null)}
      />

      {/* Draggable Snap-Point Expense Detail & Receipt Sheet (medium / full screen) */}
      <DraggableBottomSheet
        open={Boolean(receiptExpense)}
        onClose={() => setReceiptExpense(null)}
        ariaLabel="Detalle y comprobante de gasto"
        enableSnapPoints
      >
        {receiptExpense && (
          <div className="space-y-4">
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD]">
                <div className="w-9 h-9 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                  <Receipt className="w-4 h-4" />
                </div>
                <h3 className="type-section">Detalle y comprobante</h3>
              </div>
              <button
                type="button"
                onClick={() => setReceiptExpense(null)}
                aria-label="Cerrar detalle del gasto"
                className="press-spring min-w-[44px] min-h-[44px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 cursor-pointer"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            {receiptExpense.receiptImageUrl && (
              <div className="rounded-2xl overflow-hidden border border-[#1E3A8A]/18 dark:border-[#93C5FD]/25 bg-black/5">
                <img
                  src={receiptExpense.receiptImageUrl}
                  alt={`Foto del ticket: ${receiptExpense.concept}`}
                  className="w-full max-h-[260px] object-cover"
                />
              </div>
            )}

            <div className="ui-surface-muted p-4 border-dashed !border-[#1E3A8A]/25 dark:!border-[#93C5FD]/30 space-y-4">
              <div className="text-center pb-4 border-b border-dashed border-[#1E3A8A]/15 dark:border-[#93C5FD]/20">
                <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  {receiptExpense.category}
                </div>
                <div className="type-section text-[#1E3A8A] dark:text-[#93C5FD] mt-1">
                  {receiptExpense.concept}
                </div>
                <div className="type-display text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  {formatMxn(receiptExpense.amountMxn)}
                </div>
                <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums mt-0.5">
                  Reparto 50/50: {formatMxn(receiptExpense.amountMxn / 2)} cada uno
                </div>
              </div>
              <div className="type-body-sm text-[#374151] dark:text-[#D5DFEC] space-y-2">
                <div>Fecha: {receiptExpense.dateLabel}</div>
                <div>
                  Hijo:{' '}
                  {receiptExpense.child === 'todos'
                    ? 'Sofía y Mateo'
                    : CHILDREN[receiptExpense.child].name}
                </div>
                <div>
                  Pagado por:{' '}
                  {receiptExpense.paidBy === 'mama' ? 'Mariana (Mamá)' : 'Carlos (Papá)'}
                </div>
                <div className="flex items-center gap-1.5">
                  <span>Estado:</span>
                  {receiptExpense.status === 'liquidado' ? (
                    <span className="inline-flex items-center gap-1 font-semibold text-[#1E3A8A] dark:text-[#93C5FD]">
                      <AnimatedInlineCheck size={16} />
                      <span>Confirmado y liquidado</span>
                    </span>
                  ) : receiptExpense.status === 'rechazado' ? (
                    <span className="font-semibold text-[#B83B1F] dark:text-[#FFA28B]">
                      Rechazado · En aclaración
                    </span>
                  ) : (
                    <span className="font-semibold text-[#92400E] dark:text-[#FCD34D]">
                      Pendiente de liquidación
                    </span>
                  )}
                </div>
                <div>
                  Comprobante:{' '}
                  {receiptExpense.receiptNote ??
                    (receiptExpense.hasReceipt
                      ? 'Ticket escaneado en CoParenting MX'
                      : 'Sin foto adjunta por ahora')}
                </div>
              </div>
            </div>

            <div className="flex items-center gap-2">
              {onDeleteExpense && (
                <button
                  type="button"
                  onClick={() => {
                    const targetId = receiptExpense.id;
                    setReceiptExpense(null);
                    onDeleteExpense(targetId);
                  }}
                  className={`${UI_CONTROL_CLASSES.buttonMd} ui-surface-muted hover:border-[#B83B1F]/40 text-[#B83B1F] dark:text-[#FFA28B] type-body-sm font-semibold`}
                >
                  <Trash2 className="w-4 h-4 shrink-0" />
                  <span>Eliminar</span>
                </button>
              )}
              <button
                type="button"
                onClick={() => setReceiptExpense(null)}
                className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} flex-1 type-body`}
              >
                Cerrar
              </button>
            </div>
          </div>
        )}
      </DraggableBottomSheet>

      {/* Reject / Clarify Expense Modal (Prototype Flow exception state) */}
      <AnimatePresence>
        {rejectTarget && (
          <motion.div
            key="reject-backdrop"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={reduced ? REDUCED_FADE_TRANSITION : { duration: 0.2 }}
            className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-[#08101E]/45 dark:bg-black/68 backdrop-blur-[3px]"
            onClick={() => setRejectTarget(null)}
            role="dialog"
            aria-modal="true"
            aria-label="Aclarar o rechazar gasto"
          >
            <motion.div
              key="reject-card"
              initial={reduced ? { opacity: 0 } : { opacity: 0, scale: 0.92, y: 18 }}
              animate={{ opacity: 1, scale: 1, y: 0 }}
              exit={reduced ? { opacity: 0 } : { opacity: 0, scale: 0.94, y: 12 }}
              transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHEET}
              className="ui-glass-sheet w-full max-w-[380px] rounded-2xl p-4 space-y-4"
              onClick={(e) => e.stopPropagation()}
            >
              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-2 text-[#B83B1F] dark:text-[#FFA28B]">
                  <AlertTriangle className="w-5 h-5" />
                  <h3 className="type-section">Marcar gasto rechazado</h3>
                </div>
                <button
                  type="button"
                  onClick={() => setRejectTarget(null)}
                  aria-label="Cerrar diálogo"
                  className="press-spring min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 cursor-pointer"
                >
                  <X className="w-5 h-5" />
                </button>
              </div>

              <div className="ui-surface-muted p-3.5 space-y-1">
                <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                  {rejectTarget.concept}
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#C8D6E8] tabular-nums">
                  {formatMxn(rejectTarget.amountMxn)} · 50%: {formatMxn(rejectTarget.amountMxn / 2)}
                </div>
                <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  Mientras esté rechazado se excluye del saldo 50/50 hasta aclararlo.
                </div>
              </div>

              <div className="space-y-2">
                <span className="block type-label text-[#374151] dark:text-[#D5DFEC]">
                  Motivo de aclaración
                </span>
                {REJECTION_REASONS.map((reason) => (
                  <button
                    key={reason}
                    type="button"
                    onClick={() => setRejectReason(reason)}
                    className={`${UI_CONTROL_CLASSES.chipMd} w-full !justify-start text-left type-body-sm border ${
                      rejectReason === reason
                        ? 'bg-[#FFF0EB]/90 dark:bg-[#3A211B]/88 border-[#B83B1F]/40 dark:border-[#FFA28B]/40 text-[#9E2F16] dark:text-[#FFB09B] font-semibold'
                        : 'ui-glass-btn-secondary'
                    }`}
                  >
                    {reason}
                  </button>
                ))}
              </div>

              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={() => setRejectTarget(null)}
                  className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} flex-1 type-body-sm`}
                >
                  Cancelar
                </button>
                <button
                  type="button"
                  onClick={handleConfirmReject}
                  className={`${UI_CONTROL_CLASSES.buttonMd} flex-1 bg-[#B83B1F] dark:bg-[#C44324] hover:bg-[#9E2F16] text-white font-display font-bold type-body-sm`}
                >
                  Marcar rechazado
                </button>
              </div>
            </motion.div>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
    </PullToRefreshContainer>
  );
}
