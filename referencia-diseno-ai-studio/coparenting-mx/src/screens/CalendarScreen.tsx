import {
  AlertCircle,
  ArrowLeftRight,
  BellRing,
  CalendarClock,
  CheckCircle2,
  ChevronLeft,
  ChevronRight,
  Clock,
  MapPin,
  MessageSquareShare,
  Package,
  RotateCcw,
} from 'lucide-react';
import { AnimatePresence, motion } from 'motion/react';
import { useEffect, useRef, useState, type TouchEvent as ReactTouchEvent } from 'react';
import {
  LiquidContextMenu,
  PullToRefreshContainer,
  useLongPress,
} from '../components/AndroidMobilePrimitives';
import {
  AnimatedCount,
  AnimatedInlineCheck,
  EASE_EMPHATIC,
  HapticButton,
  REDUCED_FADE_TRANSITION,
  SPRING_HERO,
  SPRING_NAV,
  SPRING_SHARED,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import {
  CUSTODY_EXCHANGES,
  FAMILY_INFO,
  NOVEMBER_2026_CUSTODY,
} from '../data/mockData';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type { CustodyChangeProposal, ParentRole } from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';

const WEEKDAYS = ['Dom', 'Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb'];

const WEEKDAY_NAMES_FULL = [
  'Domingo',
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
];

const PROPOSED_TIME_OPTIONS = ['5:00 p.m.', '7:00 p.m.', '7:30 p.m.'];
const PROPOSED_LOCATION_OPTIONS = [
  'Escuela Primaria Benito Juárez (Puerta Norte)',
  'Casa de Mamá',
  'Casa de Papá',
];
const PROPOSED_REASON_OPTIONS = [
  'Ajuste por salida laboral o tráfico',
  'Actividad escolar o taller vespertino',
  'Compromiso familiar acordado',
];

interface MonthConfig {
  id: number;
  label: string;
  monthLower: string;
  daysCount: number;
  startWeekday: number;
  getParent: (day: number) => ParentRole;
}

const patternByWeekday = (weekday: number): ParentRole =>
  weekday >= 1 && weekday <= 3 ? 'papa' : 'mama';

const MONTHS_2026: MonthConfig[] = [
  {
    id: 0,
    label: 'Octubre 2026',
    monthLower: 'octubre',
    daysCount: 31,
    startWeekday: 4,
    getParent: (day) => patternByWeekday((4 + day - 1) % 7),
  },
  {
    id: 1,
    label: 'Noviembre 2026',
    monthLower: 'noviembre',
    daysCount: 30,
    startWeekday: 0,
    getParent: (day) => NOVEMBER_2026_CUSTODY[day],
  },
  {
    id: 2,
    label: 'Diciembre 2026',
    monthLower: 'diciembre',
    daysCount: 31,
    startWeekday: 2,
    getParent: (day) => patternByWeekday((2 + day - 1) % 7),
  },
];

const MONTH_GRID_VARIANTS = {
  enter: (dir: number) => ({ opacity: 0, x: dir * 32 }),
  center: { opacity: 1, x: 0 },
  exit: (dir: number) => ({ opacity: 0, x: dir * -32 }),
};

interface CalendarScreenProps {
  initialSelectedDay?: number;
  openProposalTrigger?: number;
  onOpenWhatsAppShare?: (mode: 'balance' | 'semana') => void;
  onSendCustodyReminder?: (dayLabel: string) => void;
  onRefresh?: () => void;
}

export function CalendarScreen({
  initialSelectedDay,
  openProposalTrigger = 0,
  onOpenWhatsAppShare,
  onSendCustodyReminder,
  onRefresh,
}: CalendarScreenProps = {}) {
  const [monthIdx, setMonthIdx] = useState<number>(1);
  const [monthDirection, setMonthDirection] = useState<number>(1);
  const [calendarView, setCalendarView] = useState<'month' | 'week'>('month');
  const [selectedDay, setSelectedDay] = useState<number>(
    initialSelectedDay ?? FAMILY_INFO.todayDayNumber
  );
  const [contextDay, setContextDay] = useState<number | null>(null);
  const swipeTouchStartRef = useRef<{ x: number; y: number } | null>(null);

  // Prototype Flow exception state: Cambio de custodia (empty by default; preserves original family schedule)
  const [custodyChanges, setCustodyChanges] = useState<Record<string, CustodyChangeProposal>>({});
  const [editingExchangeId, setEditingExchangeId] = useState<string | null>(null);
  const [draftTime, setDraftTime] = useState<string>(PROPOSED_TIME_OPTIONS[1]);
  const [draftLocation, setDraftLocation] = useState<string>(PROPOSED_LOCATION_OPTIONS[0]);
  const [draftReason, setDraftReason] = useState<string>(PROPOSED_REASON_OPTIONS[0]);

  const reduced = usePrefersReducedMotion();
  const { bindLongPress, consumeLongPressFired } = useLongPress<number>((day) => {
    setSelectedDay(day);
    setContextDay(day);
  });

  useEffect(() => {
    if (initialSelectedDay !== undefined) {
      setMonthIdx(1);
      setSelectedDay(initialSelectedDay);
      if (!openProposalTrigger) {
        setEditingExchangeId(null);
      }
    }
  }, [initialSelectedDay, openProposalTrigger]);

  useEffect(() => {
    if (!openProposalTrigger) return;
    const nextExchange =
      CUSTODY_EXCHANGES.find((ex) => ex.day >= FAMILY_INFO.todayDayNumber) ??
      CUSTODY_EXCHANGES[0];
    if (!nextExchange) return;
    setMonthIdx(1);
    setSelectedDay(nextExchange.day);
    setEditingExchangeId(nextExchange.id);
    setDraftTime('7:00 p.m.');
    setDraftLocation(nextExchange.location);
    setDraftReason(PROPOSED_REASON_OPTIONS[0]);
  }, [openProposalTrigger]);

  const currentMonth = MONTHS_2026[monthIdx];
  const isNovember = monthIdx === 1;
  const daysArray = Array.from({ length: currentMonth.daysCount }, (_, i) => i + 1);
  const leadingBlanks = Array.from({ length: currentMonth.startWeekday }, () => null);
  const flatCells: (number | null)[] = [...leadingBlanks, ...daysArray];
  while (flatCells.length % 7 !== 0) {
    flatCells.push(null);
  }
  const weekRows: (number | null)[][] = [];
  for (let i = 0; i < flatCells.length; i += 7) {
    weekRows.push(flatCells.slice(i, i + 7));
  }

  const selectedParent = currentMonth.getParent(selectedDay);
  const selectedDayOfWeek =
    WEEKDAY_NAMES_FULL[(currentMonth.startWeekday + selectedDay - 1) % 7];
  const dayExchange = isNovember
    ? CUSTODY_EXCHANGES.find((ex) => ex.day === selectedDay)
    : undefined;
  const activeChange = dayExchange ? custodyChanges[dayExchange.id] : undefined;

  const mamaDays = daysArray.filter((d) => currentMonth.getParent(d) === 'mama').length;
  const papaDays = daysArray.length - mamaDays;
  const mamaRatio = daysArray.length > 0 ? mamaDays / daysArray.length : 0.5;

  const handleChangeMonth = (nextIdx: number) => {
    if (nextIdx < 0 || nextIdx >= MONTHS_2026.length) return;
    triggerAndroidHaptic('tap');
    setMonthDirection(nextIdx > monthIdx ? 1 : -1);
    setMonthIdx(nextIdx);
    setSelectedDay(nextIdx === 1 ? FAMILY_INFO.todayDayNumber : 1);
    setEditingExchangeId(null);
  };

  const selectedWeekIdx = Math.max(
    0,
    weekRows.findIndex((row) => row.includes(selectedDay))
  );

  const handleStepWeek = (delta: -1 | 1) => {
    triggerAndroidHaptic('tap');
    setMonthDirection(delta);
    const targetWeek = selectedWeekIdx + delta;
    if (targetWeek >= 0 && targetWeek < weekRows.length) {
      const firstValid = weekRows[targetWeek].find((d): d is number => d !== null);
      if (firstValid !== undefined) {
        setSelectedDay(firstValid);
        setEditingExchangeId(null);
      }
    } else if (delta > 0 && monthIdx < MONTHS_2026.length - 1) {
      handleChangeMonth(monthIdx + 1);
    } else if (delta < 0 && monthIdx > 0) {
      handleChangeMonth(monthIdx - 1);
    }
  };

  const handleGridTouchStart = (e: ReactTouchEvent<HTMLDivElement>) => {
    if (e.touches.length !== 1) return;
    swipeTouchStartRef.current = {
      x: e.touches[0].clientX,
      y: e.touches[0].clientY,
    };
  };

  const handleGridTouchEnd = (e: ReactTouchEvent<HTMLDivElement>) => {
    if (!swipeTouchStartRef.current || e.changedTouches.length === 0) return;
    const dx = e.changedTouches[0].clientX - swipeTouchStartRef.current.x;
    const dy = e.changedTouches[0].clientY - swipeTouchStartRef.current.y;
    swipeTouchStartRef.current = null;
    if (Math.abs(dx) > 48 && Math.abs(dx) > Math.abs(dy) * 1.25) {
      if (calendarView === 'week') {
        handleStepWeek(dx < 0 ? 1 : -1);
      } else {
        handleChangeMonth(dx < 0 ? monthIdx + 1 : monthIdx - 1);
      }
    }
  };

  const handleStartProposal = (exchangeId: string, currentLocation: string) => {
    triggerAndroidHaptic('tap');
    setEditingExchangeId(exchangeId);
    setDraftTime('7:00 p.m.');
    setDraftLocation(currentLocation);
    setDraftReason(PROPOSED_REASON_OPTIONS[0]);
  };

  const handleSubmitProposal = () => {
    if (!dayExchange) return;
    triggerAndroidHaptic('confirm');
    setCustodyChanges((prev) => ({
      ...prev,
      [dayExchange.id]: {
        exchangeId: dayExchange.id,
        originalTime: dayExchange.time,
        proposedTime: draftTime,
        originalLocation: dayExchange.location,
        proposedLocation: draftLocation,
        reason: draftReason,
        status: 'pendiente',
      },
    }));
    setEditingExchangeId(null);
  };

  const handleConfirmChange = (exchangeId: string) => {
    triggerAndroidHaptic('confirm');
    setCustodyChanges((prev) => {
      const existing = prev[exchangeId];
      if (!existing) return prev;
      return {
        ...prev,
        [exchangeId]: { ...existing, status: 'confirmado' },
      };
    });
  };

  const handleRestoreOriginal = (exchangeId: string) => {
    triggerAndroidHaptic('tap');
    setCustodyChanges((prev) => {
      const next = { ...prev };
      delete next[exchangeId];
      return next;
    });
    setEditingExchangeId(null);
  };

  const visibleWeekRows =
    calendarView === 'week' ? [weekRows[selectedWeekIdx] ?? weekRows[0]] : weekRows;

  return (
    <PullToRefreshContainer
      onRefresh={() => onRefresh?.()}
      refreshLabel="Actualizando calendario..."
    >
    <div className="pb-[220px]">
      <ScreenHeader
        title="Calendario"
        subtitle={`${currentMonth.label} · Custodia e intercambios`}
        scrollLinked
        rightSlot={
          onOpenWhatsAppShare ? (
            <button
              type="button"
              onClick={() => {
                triggerAndroidHaptic('tap');
                onOpenWhatsAppShare('semana');
              }}
              aria-label="Compartir semana por WhatsApp"
              className={`${UI_CONTROL_CLASSES.buttonSm} ui-glass-btn-secondary type-label`}
            >
              <MessageSquareShare className="w-4 h-4" />
              <span>WhatsApp</span>
            </button>
          ) : undefined
        }
      />

      <div className="px-4 pt-4 space-y-6">
        {/* Legend + Summary + Horizontal Thumb-Swipe Calendar Grid */}
        <StaggerItem index={0} tier="hero">
          <div
            data-no-swipe="true"
            onTouchStart={handleGridTouchStart}
            onTouchEnd={handleGridTouchEnd}
            className="ui-card overflow-hidden"
          >
            {/* View toggle: Mes / Semana */}
            <div className="flex items-center justify-between gap-2 mb-2">
              <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                Desliza ↔ para cambiar {calendarView === 'week' ? 'semana' : 'mes'}
              </span>
              <div className="inline-flex rounded-full ui-surface-muted p-0.5">
                {(['month', 'week'] as const).map((v) => (
                  <button
                    key={v}
                    type="button"
                    onClick={() => {
                      triggerAndroidHaptic('tap');
                      setCalendarView(v);
                    }}
                    className={`px-3 py-1 rounded-full text-[0.72rem] font-display font-bold cursor-pointer transition-colors ${
                      calendarView === v
                        ? 'ui-glass-btn-primary text-white'
                        : 'text-[#334155] dark:text-[#C8D9EF]'
                    }`}
                  >
                    {v === 'month' ? 'Mes' : 'Semana'}
                  </button>
                ))}
              </div>
            </div>

            {/* Month/Week switcher row with full 48x48 touch targets */}
            <div className="flex items-center justify-between gap-2 mb-3">
              <button
                type="button"
                onClick={() =>
                  calendarView === 'week'
                    ? handleStepWeek(-1)
                    : handleChangeMonth(monthIdx - 1)
                }
                disabled={calendarView === 'month' && monthIdx === 0}
                aria-label={calendarView === 'week' ? 'Semana anterior' : 'Mes anterior'}
                className="press-spring min-w-[48px] min-h-[48px] rounded-xl flex items-center justify-center text-[#1E3A8A] dark:text-[#93C5FD] disabled:opacity-30 cursor-pointer"
              >
                <ChevronLeft className="w-5 h-5" />
              </button>
              <div className="text-center flex-1 min-w-0">
                <h2 className="type-card text-[#1E3A8A] dark:text-[#93C5FD]">
                  {currentMonth.label}
                </h2>
                <div className="flex items-center justify-center gap-4 type-label text-[#465363] dark:text-[#C8D6E8] mt-1 tabular-nums">
                  <span className="flex items-center gap-1.5">
                    <span className="w-2.5 h-2.5 rounded-full bg-[#1E3A8A] dark:bg-[#60A5FA]" />
                    Mamá (<AnimatedCount value={mamaDays} durationMs={460} />)
                  </span>
                  <span className="flex items-center gap-1.5">
                    <span className="w-2.5 h-2.5 rounded-full bg-[#FF6B4A]" />
                    Papá (<AnimatedCount value={papaDays} durationMs={460} />)
                  </span>
                </div>
              </div>
              <button
                type="button"
                onClick={() =>
                  calendarView === 'week'
                    ? handleStepWeek(1)
                    : handleChangeMonth(monthIdx + 1)
                }
                disabled={
                  calendarView === 'month' && monthIdx === MONTHS_2026.length - 1
                }
                aria-label={calendarView === 'week' ? 'Semana siguiente' : 'Mes siguiente'}
                className="press-spring min-w-[48px] min-h-[48px] rounded-xl flex items-center justify-center text-[#1E3A8A] dark:text-[#93C5FD] disabled:opacity-30 cursor-pointer"
              >
                <ChevronRight className="w-5 h-5" />
              </button>
            </div>

            {/* Subtle live GPU ratio bar for current month custody split */}
            <div
              aria-hidden="true"
              className="relative h-1.5 rounded-full bg-[#FF6B4A]/35 dark:bg-[#FF6B4A]/45 overflow-hidden mb-4"
            >
              <motion.div
                initial={reduced ? false : { scaleX: 0 }}
                animate={{ scaleX: mamaRatio }}
                transition={
                  reduced
                    ? { duration: 0 }
                    : { duration: 0.55, ease: EASE_EMPHATIC }
                }
                style={{ transformOrigin: 'left center' }}
                className="h-full w-full bg-[#1E3A8A] dark:bg-[#60A5FA] rounded-full"
              />
            </div>

            {/* Weekday headers */}
            <div className="grid grid-cols-7 gap-1 mb-2">
              {WEEKDAYS.map((dayName) => (
                <div
                  key={dayName}
                  className="text-center type-section-label text-[#4E5B6B] dark:text-[#9DB3CE] py-1"
                >
                  {dayName}
                </div>
              ))}
            </div>

            {/* Directional slide + week-row staggered month/week grid */}
            <AnimatePresence mode="wait" initial={false} custom={monthDirection}>
              <motion.div
                key={`${currentMonth.id}-${calendarView}-${calendarView === 'week' ? selectedWeekIdx : 'all'}`}
                custom={monthDirection}
                variants={reduced ? undefined : MONTH_GRID_VARIANTS}
                initial={reduced ? false : 'enter'}
                animate={reduced ? { opacity: 1 } : 'center'}
                exit={reduced ? { opacity: 1 } : 'exit'}
                transition={
                  reduced
                    ? { duration: 0 }
                    : {
                        x: SPRING_NAV,
                        opacity: { duration: 0.18, ease: EASE_EMPHATIC },
                      }
                }
                className="space-y-1"
              >
                {visibleWeekRows.map((row, rowIdx) => {
                  const isEarlyRow = rowIdx < 2;
                  const rowDelay = isEarlyRow
                    ? rowIdx * 0.045
                    : 0.09 + (rowIdx - 2) * 0.05;

                  return (
                    <motion.div
                      key={`${currentMonth.id}-week-${rowIdx}`}
                      initial={
                        reduced
                          ? false
                          : { opacity: 0, y: isEarlyRow ? 8 : 12 }
                      }
                      animate={{ opacity: 1, y: 0 }}
                      transition={
                        reduced
                          ? { duration: 0 }
                          : isEarlyRow
                            ? {
                                ...SPRING_HERO,
                                delay: rowDelay,
                                opacity: { duration: 0.2, delay: rowDelay },
                              }
                            : {
                                duration: 0.28,
                                delay: rowDelay,
                                ease: EASE_EMPHATIC,
                              }
                      }
                      className="grid grid-cols-7 gap-1"
                    >
                      {row.map((day, colIdx) => {
                        if (day === null) {
                          return <div key={`blank-${rowIdx}-${colIdx}`} aria-hidden="true" />;
                        }

                        const parent = currentMonth.getParent(day);
                        const isSelected = selectedDay === day;
                        const isToday = isNovember && day === FAMILY_INFO.todayDayNumber;
                        const matchingExchange = isNovember
                          ? CUSTODY_EXCHANGES.find((ex) => ex.day === day)
                          : undefined;
                        const hasExchange = Boolean(matchingExchange);
                        const isModified =
                          matchingExchange !== undefined &&
                          Boolean(custodyChanges[matchingExchange.id]);

                        const baseBg =
                          parent === 'mama'
                            ? 'bg-[#EBF2FF] text-[#1E3A8A] dark:bg-[#1E365E] dark:text-[#BFDBFE]'
                            : 'bg-[#FFF0EB] text-[#9E2F16] dark:bg-[#3B201A] dark:text-[#FFB09B]';

                        return (
                          <button
                            key={day}
                            type="button"
                            {...bindLongPress(day)}
                            onClick={() => {
                              if (consumeLongPressFired()) return;
                              triggerAndroidHaptic('tap');
                              setSelectedDay(day);
                              setEditingExchangeId(null);
                            }}
                            aria-label={`${day} de ${currentMonth.monthLower}, con ${parent === 'mama' ? 'Mamá' : 'Papá'}${hasExchange ? ', hay intercambio' : ''}${isModified ? ', cambio de custodia activo' : ''}. Mantén presionado para acciones rápidas.`}
                            className={`press-spring relative min-h-[48px] rounded-xl flex flex-col items-center justify-center type-label tabular-nums cursor-pointer select-none focus-visible:outline-2 focus-visible:outline-[#1E3A8A] dark:focus-visible:outline-[#93C5FD] ${
                              isSelected
                                ? parent === 'mama'
                                  ? 'bg-[#1E3A8A] dark:bg-[#1D4ED8] text-white shadow-[0_4px_12px_rgba(30,58,138,0.32)] scale-[1.03]'
                                  : 'bg-[#B83B1F] dark:bg-[#C44324] text-white shadow-[0_4px_12px_rgba(184,59,31,0.32)] scale-[1.03]'
                                : `${baseBg}`
                            } ${isToday && !isSelected ? 'ring-2 ring-[#D97706] dark:ring-[#FCD34D]' : ''}`}
                          >
                            {isModified && (
                              <span
                                aria-hidden="true"
                                className="absolute top-1 right-1 w-2 h-2 rounded-full bg-[#D97706] dark:bg-[#FCD34D]"
                              />
                            )}
                            <span>{day}</span>
                            {hasExchange && (
                              <span
                                className={`text-[10px] leading-none mt-0.5 font-extrabold ${
                                  isSelected ? 'text-white' : 'text-[#92400E] dark:text-[#FCD34D]'
                                }`}
                              >
                                ⇄
                              </span>
                            )}
                          </button>
                        );
                      })}
                    </motion.div>
                  );
                })}
              </motion.div>
            </AnimatePresence>
            <p className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] mt-4">
              ⇄ Intercambio programado · Mantén presionado cualquier día para menú rápido.
            </p>
          </div>
        </StaggerItem>

        {/* Selected Day Detail + Cambio de Custodia exception state */}
        <StaggerItem index={1} tier="primary">
          <AnimatePresence mode="wait">
            <motion.section
              key={`${currentMonth.id}-${selectedDay}`}
              layoutId={
                !reduced && isNovember && selectedDay === 23
                  ? 'shared-next-exchange'
                  : undefined
              }
              initial={reduced ? { opacity: 0 } : { opacity: 0, y: 10, scale: 0.985 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              exit={reduced ? { opacity: 0 } : { opacity: 0, y: -6, scale: 0.99 }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      layout: SPRING_SHARED,
                      ...SPRING_HERO,
                      opacity: { duration: 0.18, ease: EASE_EMPHATIC },
                    }
              }
              className="ui-card space-y-4"
            >
              <div className="flex items-start justify-between gap-2">
                <div className="min-w-0">
                  <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                    {isNovember && selectedDay === FAMILY_INFO.todayDayNumber
                      ? 'Hoy'
                      : 'Día seleccionado'}
                  </div>
                  <h3 className="type-section text-[#1F2933] dark:text-[#F4F1EA] mt-1">
                    {selectedDayOfWeek} {selectedDay} de {currentMonth.monthLower}
                  </h3>
                </div>
                <span
                  className={`ui-chip-sm type-label transition-colors shrink-0 ${
                    selectedParent === 'mama'
                      ? 'bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#A5CEFE]'
                      : 'bg-[#FFF0EB] dark:bg-[#361E19] text-[#9E2F16] dark:text-[#FFB09B]'
                  }`}
                >
                  <span
                    aria-hidden="true"
                    className={`w-2 h-2 rounded-full shrink-0 ${
                      selectedParent === 'mama'
                        ? 'bg-[#1E3A8A] dark:bg-[#60A5FA]'
                        : 'bg-[#FF6B4A]'
                    }`}
                  />
                  <span>{selectedParent === 'mama' ? 'Con Mamá' : 'Con Papá'}</span>
                </span>
              </div>

              {dayExchange ? (
                <div className="space-y-3">
                  {/* Active Cambio de Custodia state banner */}
                  {activeChange && (
                    <div
                      role="status"
                      className={`rounded-2xl p-4 space-y-3 border ${
                        activeChange.status === 'confirmado'
                          ? 'bg-[#EBF2FF] dark:bg-[#1D355C] border-[#1E3A8A]/25 dark:border-[#93C5FD]/30 text-[#1E3A8A] dark:text-[#A5CEFE]'
                          : 'ui-surface-amber'
                      }`}
                    >
                      <div className="flex items-start justify-between gap-2 flex-wrap">
                        <div className="flex items-center gap-2 type-card">
                          {activeChange.status === 'confirmado' ? (
                            <AnimatedInlineCheck size={18} />
                          ) : (
                            <AlertCircle className="w-4 h-4 shrink-0" />
                          )}
                          <span>
                            {activeChange.status === 'confirmado'
                              ? 'Cambio de custodia confirmado'
                              : 'Cambio de custodia propuesto'}
                          </span>
                        </div>
                        <span className="type-label opacity-90">
                          {activeChange.status === 'confirmado'
                            ? 'Acordado ✓'
                            : 'Pendiente de acuerdo'}
                        </span>
                      </div>

                      <div className="type-body-sm space-y-1">
                        <div>
                          Horario: <span className="line-through opacity-75">{activeChange.originalTime}</span>{' '}
                          → <strong>{activeChange.proposedTime}</strong>
                        </div>
                        <div>
                          Lugar: <strong>{activeChange.proposedLocation}</strong>
                        </div>
                        <div>Motivo: {activeChange.reason}</div>
                      </div>

                      <div className="flex items-center gap-2 flex-wrap pt-1">
                        {activeChange.status === 'pendiente' && (
                          <HapticButton
                            type="button"
                            onClick={() => handleConfirmChange(dayExchange.id)}
                            className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} flex-1 type-body-sm`}
                          >
                            <CheckCircle2 className="w-4 h-4 shrink-0" />
                            <span>Aprobar y confirmar acuerdo</span>
                          </HapticButton>
                        )}
                        <button
                          type="button"
                          onClick={() => handleRestoreOriginal(dayExchange.id)}
                          className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} flex-1 type-body-sm`}
                        >
                          <RotateCcw className="w-4 h-4 shrink-0" />
                          <span>Restaurar original</span>
                        </button>
                      </div>
                    </div>
                  )}

                  <div className="ui-surface-muted p-4 space-y-2">
                    <div className="flex items-center justify-between gap-2 flex-wrap">
                      <div className="flex items-center gap-2 type-card text-[#1E3A8A] dark:text-[#93C5FD]">
                        <ArrowLeftRight className="w-4 h-4 shrink-0" />
                        <span>{dayExchange.summary}</span>
                      </div>
                      {!activeChange && (
                        <span className="ui-chip-sm bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#A5CEFE] type-label">
                          <CheckCircle2 className="w-3.5 h-3.5 shrink-0" />
                          <span>Confirmado</span>
                        </span>
                      )}
                    </div>
                    <div className="type-body-sm text-[#374151] dark:text-[#D5DFEC] space-y-2">
                      <div className="flex items-center gap-2">
                        <Clock className="w-4 h-4 text-[#4E5B6B] dark:text-[#9DB3CE] shrink-0" />
                        <span>{activeChange ? activeChange.proposedTime : dayExchange.time}</span>
                      </div>
                      <div className="flex items-start gap-2">
                        <MapPin className="w-4 h-4 text-[#4E5B6B] dark:text-[#9DB3CE] mt-1 shrink-0" />
                        <span>
                          {activeChange ? activeChange.proposedLocation : dayExchange.location}
                        </span>
                      </div>
                      <div className="flex items-start gap-2">
                        <Package className="w-4 h-4 text-[#1E3A8A] dark:text-[#93C5FD] mt-1 shrink-0" />
                        <span>Qué llevar: {dayExchange.itemsToBring.join(', ')}</span>
                      </div>
                    </div>
                    {dayExchange.notes && (
                      <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] pt-2 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14">
                        Nota: {dayExchange.notes}
                      </p>
                    )}
                  </div>

                  {/* Inline Cambio de Custodia proposal form or trigger button */}
                  {editingExchangeId === dayExchange.id ? (
                    <div className="ui-card space-y-3 border-[#D97706]/30 dark:border-[#FCD34D]/30">
                      <div className="type-card text-[#1E3A8A] dark:text-[#93C5FD]">
                        Proponer cambio de custodia
                      </div>
                      <div className="space-y-2">
                        <label
                          htmlFor="custody-change-time"
                          className="block type-label text-[#374151] dark:text-[#D5DFEC]"
                        >
                          Nuevo horario propuesto
                        </label>
                        <div className="grid grid-cols-3 gap-2">
                          {PROPOSED_TIME_OPTIONS.map((t) => (
                            <button
                              key={t}
                              type="button"
                              onClick={() => setDraftTime(t)}
                              className={`${UI_CONTROL_CLASSES.chipMd} !px-2 type-label border ${
                                draftTime === t
                                  ? 'ui-glass-btn-primary'
                                  : 'ui-glass-btn-secondary'
                              }`}
                            >
                              {t}
                            </button>
                          ))}
                        </div>
                      </div>

                      <div className="space-y-1.5">
                        <label
                          htmlFor="custody-change-loc"
                          className="block type-label text-[#374151] dark:text-[#D5DFEC]"
                        >
                          Lugar de entrega
                        </label>
                        <select
                          id="custody-change-loc"
                          value={draftLocation}
                          onChange={(e) => setDraftLocation(e.target.value)}
                          className={`${UI_CONTROL_CLASSES.selectMd} w-full type-body-sm`}
                        >
                          {PROPOSED_LOCATION_OPTIONS.map((loc) => (
                            <option key={loc} value={loc}>
                              {loc}
                            </option>
                          ))}
                        </select>
                      </div>

                      <div className="space-y-1.5">
                        <label
                          htmlFor="custody-change-reason"
                          className="block type-label text-[#374151] dark:text-[#D5DFEC]"
                        >
                          Motivo breve
                        </label>
                        <select
                          id="custody-change-reason"
                          value={draftReason}
                          onChange={(e) => setDraftReason(e.target.value)}
                          className={`${UI_CONTROL_CLASSES.selectMd} w-full type-body-sm`}
                        >
                          {PROPOSED_REASON_OPTIONS.map((r) => (
                            <option key={r} value={r}>
                              {r}
                            </option>
                          ))}
                        </select>
                      </div>

                      <div className="flex items-center gap-2 pt-1">
                        <button
                          type="button"
                          onClick={() => setEditingExchangeId(null)}
                          className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} flex-1 type-body-sm`}
                        >
                          Cancelar
                        </button>
                        <button
                          type="button"
                          onClick={handleSubmitProposal}
                          className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} flex-1 type-body-sm`}
                        >
                          Proponer cambio
                        </button>
                      </div>
                    </div>
                  ) : (
                    !activeChange &&
                    dayExchange.day >= FAMILY_INFO.todayDayNumber && (
                      <button
                        type="button"
                        onClick={() =>
                          handleStartProposal(dayExchange.id, dayExchange.location)
                        }
                        className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} w-full type-body-sm`}
                      >
                        <CalendarClock className="w-4 h-4 shrink-0" />
                        <span>Proponer cambio de custodia</span>
                      </button>
                    )
                  )}
                </div>
              ) : (
                <div className="ui-surface-muted p-4 space-y-3">
                  <p className="type-body-sm text-[#374151] dark:text-[#D5DFEC]">
                    Día regular de convivencia con{' '}
                    <strong className="text-[#1F2933] dark:text-[#F4F1EA]">
                      {selectedParent === 'mama' ? 'Mamá (Mariana)' : 'Papá (Carlos)'}
                    </strong>
                    . Sin intercambio programado para esta fecha.
                  </p>
                  {isNovember && selectedDay === FAMILY_INFO.todayDayNumber && (
                    <button
                      type="button"
                      onClick={() => setSelectedDay(23)}
                      className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} w-full type-body-sm`}
                    >
                      <CalendarClock className="w-4 h-4 shrink-0" />
                      <span>Ver entrega de mañana (lun 23) o proponer cambio</span>
                    </button>
                  )}
                </div>
              )}
            </motion.section>
          </AnimatePresence>
        </StaggerItem>

        {/* Lista de intercambios de custodia */}
        <section className="space-y-2">
          <StaggerItem index={2} tier="subtle">
            <h3 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
              Intercambios de custodia ⇄
            </h3>
          </StaggerItem>
          <div className="space-y-4">
            {CUSTODY_EXCHANGES.map((ex, idx) => {
              const isPast = ex.day < FAMILY_INFO.todayDayNumber;
              const change = custodyChanges[ex.id];
              return (
                <StaggerItem key={ex.id} index={idx} stepSec={0.055} tier="secondary" revealOnScroll>
                  <button
                    type="button"
                    onClick={() => {
                      if (!isNovember) {
                        setMonthDirection(1 > monthIdx ? 1 : -1);
                        setMonthIdx(1);
                      }
                      setSelectedDay(ex.day);
                      setEditingExchangeId(null);
                    }}
                    className={`ui-card-interactive w-full text-left cursor-pointer space-y-2 ${
                      isNovember && selectedDay === ex.day
                        ? 'ring-2 ring-[#1E3A8A] dark:ring-[#93C5FD]'
                        : ''
                    } ${isPast ? 'opacity-80' : ''}`}
                  >
                    <div className="flex items-center justify-between gap-2 flex-wrap">
                      <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD]">
                        {ex.dateLabel}
                      </span>
                      <div className="flex items-center gap-2">
                        {change && (
                          <span
                            className={`ui-chip-sm !min-h-[28px] !py-0.5 type-label ${
                              change.status === 'confirmado'
                                ? 'bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#A5CEFE]'
                                : 'ui-surface-amber'
                            }`}
                          >
                            {change.status === 'confirmado'
                              ? 'Cambio confirmado ✓'
                              : 'Cambio propuesto'}
                          </span>
                        )}
                        <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums">
                          {change ? change.proposedTime : ex.time}
                        </span>
                      </div>
                    </div>
                    <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                      {ex.summary}
                    </div>
                    <div className="type-body-sm text-[#374151] dark:text-[#D5DFEC]">
                      Entrega: {ex.fromParent === 'mama' ? 'Mamá (Mariana)' : 'Papá (Carlos)'} ·
                      Recibe: {ex.toParent === 'mama' ? 'Mamá (Mariana)' : 'Papá (Carlos)'}
                    </div>
                    <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] flex items-start gap-2">
                      <MapPin className="w-4 h-4 text-[#4E5B6B] dark:text-[#9DB3CE] mt-1 shrink-0" />
                      <span>{change ? change.proposedLocation : ex.location}</span>
                    </div>
                    <div className="pt-2 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 type-label text-[#1E3A8A] dark:text-[#A5CEFE] flex items-start gap-1.5">
                      <Package className="w-3.5 h-3.5 shrink-0 mt-0.5" />
                      <span>Llevar: {ex.itemsToBring.join(' · ')}</span>
                    </div>
                  </button>
                </StaggerItem>
              );
            })}
          </div>
        </section>
      </div>

      {/* Long-Press Floating Liquid Glass Context Menu for Calendar Dates */}
      <LiquidContextMenu
        open={contextDay !== null}
        title={
          contextDay !== null
            ? `${WEEKDAY_NAMES_FULL[(currentMonth.startWeekday + contextDay - 1) % 7]} ${contextDay} de ${currentMonth.monthLower}`
            : ''
        }
        subtitle={
          contextDay !== null
            ? `Convivencia con ${currentMonth.getParent(contextDay) === 'mama' ? 'Mamá (Mariana)' : 'Papá (Carlos)'}`
            : undefined
        }
        onClose={() => setContextDay(null)}
        items={[
          {
            id: 'propose',
            label: 'Proponer cambio de custodia',
            subtitle: 'Ajustar horario o lugar de entrega',
            Icon: CalendarClock,
            tone: 'primary',
            onSelect: () => {
              const targetEx =
                (isNovember && contextDay !== null
                  ? CUSTODY_EXCHANGES.find((ex) => ex.day === contextDay)
                  : undefined) ??
                CUSTODY_EXCHANGES.find((ex) => ex.day >= FAMILY_INFO.todayDayNumber) ??
                CUSTODY_EXCHANGES[0];
              if (targetEx) {
                setMonthIdx(1);
                setSelectedDay(targetEx.day);
                handleStartProposal(targetEx.id, targetEx.location);
              }
            },
          },
          {
            id: 'remind',
            label: 'Enviar recordatorio a Carlos',
            subtitle: 'Preparar aviso amable en Mensajes',
            Icon: BellRing,
            onSelect: () => {
              if (contextDay !== null) {
                onSendCustodyReminder?.(
                  `${contextDay} de ${currentMonth.monthLower}`
                );
              }
            },
          },
          ...(onOpenWhatsAppShare
            ? [
                {
                  id: 'whatsapp',
                  label: 'Compartir semana por WhatsApp',
                  subtitle: 'Resumen limpio y neutral de entregas',
                  Icon: MessageSquareShare,
                  onSelect: () => onOpenWhatsAppShare('semana'),
                },
              ]
            : []),
        ]}
      />
    </div>
    </PullToRefreshContainer>
  );
}
