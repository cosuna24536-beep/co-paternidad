import {
  BookHeart,
  CalendarClock,
  CalendarDays,
  Grid2x2,
  HeartPulse,
  Home,
  ListChecks,
  MessageCircleHeart,
  Plus,
  Receipt,
  Sparkles,
  Wallet,
  type LucideIcon,
} from 'lucide-react';
import { AnimatePresence, LayoutGroup, motion } from 'motion/react';
import { useEffect, useState, type RefObject } from 'react';
import type { ScreenId } from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import {
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  HapticButton,
  MOTION_TOKENS,
  REDUCED_FADE_TRANSITION,
  SPRING_NAV,
  SPRING_SHARED,
  SPRING_SOFT,
  usePrefersReducedMotion,
} from './MotionPrimitives';

export type NavBarStyle =
  | 'split'
  | 'edge'
  | 'expanding'
  | 'centered'
  | 'floating-bubble'
  | 'compact-edge';

export const NAV_STYLE_OPTIONS: {
  id: NavBarStyle;
  label: string;
  description: string;
}[] = [
  {
    id: 'split',
    label: 'Dividida',
    description: 'Cápsula limpia + botón «+» aparte',
  },
  {
    id: 'edge',
    label: 'Borde',
    description: 'A ras inferior con línea superior',
  },
  {
    id: 'expanding',
    label: 'Expandible',
    description: 'Pastilla activa con texto integrado',
  },
  {
    id: 'centered',
    label: 'Centrada',
    description: 'Dock flotante con «+» al centro',
  },
  {
    id: 'floating-bubble',
    label: 'Burbuja flotante',
    description: '5 iconos en cápsula elevada con escala',
  },
  {
    id: 'compact-edge',
    label: 'Borde derecho',
    description: 'Iconos al borde derecho + texto horizontal',
  },
];

interface BottomNavProps {
  activeScreen: ScreenId;
  navStyle?: NavBarStyle;
  onNavigate: (screen: ScreenId) => void;
  onOpenAddExpense: () => void;
  onQuickProposeCustody?: () => void;
  onQuickAddTask?: () => void;
  onQuickAddDiary?: () => void;
  onQuickNewMessage?: () => void;
  onOpenEmergencyKit?: () => void;
  onOpenMoreMenu: () => void;
  unreadMessages?: number;
  isAddExpenseOpen?: boolean;
  fabButtonRef?: RefObject<HTMLButtonElement | null>;
  showFirstTimeHint?: boolean;
  onDismissHint?: () => void;
  swipeOffsetX?: number;
}

const MORE_SCREENS: ScreenId[] = [
  'ia',
  'salud',
  'escuela',
  'documentos',
  'tareas',
  'diario',
  'reportes',
];

interface NavDestination {
  id: 'inicio' | 'calendario' | 'gastos' | 'mensajes' | 'mas';
  label: string;
  ariaLabel: string;
  Icon: LucideIcon;
}

const DESTINATIONS: NavDestination[] = [
  { id: 'inicio', label: 'Inicio', ariaLabel: 'Inicio', Icon: Home },
  { id: 'calendario', label: 'Calendario', ariaLabel: 'Calendario', Icon: CalendarDays },
  { id: 'gastos', label: 'Gastos', ariaLabel: 'Gastos', Icon: Wallet },
  { id: 'mensajes', label: 'Mensajes', ariaLabel: 'Mensajes', Icon: MessageCircleHeart },
  { id: 'mas', label: 'Más', ariaLabel: 'Más secciones', Icon: Grid2x2 },
];

export function BottomNav({
  activeScreen,
  navStyle = 'split',
  onNavigate,
  onOpenAddExpense,
  onQuickProposeCustody,
  onQuickAddTask,
  onQuickAddDiary,
  onQuickNewMessage,
  onOpenEmergencyKit,
  onOpenMoreMenu,
  unreadMessages = 0,
  isAddExpenseOpen = false,
  fabButtonRef,
  showFirstTimeHint = false,
  onDismissHint,
  swipeOffsetX = 0,
}: BottomNavProps) {
  const reduced = usePrefersReducedMotion();
  const [isQuickActionsOpen, setIsQuickActionsOpen] = useState(false);
  const isMoreActive = MORE_SCREENS.includes(activeScreen);

  useEffect(() => {
    if (isAddExpenseOpen) {
      setIsQuickActionsOpen(false);
    }
  }, [isAddExpenseOpen]);

  useEffect(() => {
    if (!isQuickActionsOpen) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        setIsQuickActionsOpen(false);
        fabButtonRef?.current?.focus();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [isQuickActionsOpen, fabButtonRef]);

  const isEdge = navStyle === 'edge';
  const isSplit = navStyle === 'split';
  const isExpanding = navStyle === 'expanding';
  const isCentered = navStyle === 'centered';
  const isFloatingBubble = navStyle === 'floating-bubble';
  const isCompactEdge = navStyle === 'compact-edge';

  // Subtle gesture-coupled nudge on the active indicator while swiping horizontally
  const pillGestureShift =
    reduced || isCompactEdge ? 0 : Math.max(-12, Math.min(12, -swipeOffsetX * 0.22));

  const isActiveDestination = (id: NavDestination['id']) =>
    id === 'mas' ? isMoreActive : activeScreen === id;

  const handlePressDestination = (id: NavDestination['id']) => {
    triggerAndroidHaptic('tap');
    if (isQuickActionsOpen) setIsQuickActionsOpen(false);
    if (id === 'mas') {
      onOpenMoreMenu();
    } else {
      onNavigate(id);
    }
  };

  const quickActions: {
    id: string;
    label: string;
    subtitle: string;
    Icon: LucideIcon;
    iconBgClass: string;
    onSelect: () => void;
  }[] = [
    {
      id: 'expense',
      label: 'Registrar gasto 50/50',
      subtitle: 'Ticket y reparto en MXN',
      Icon: Receipt,
      iconBgClass:
        'bg-[#DBEAFE] dark:bg-[#1E3A8A]/70 text-[#1D4ED8] dark:text-[#93C5FD]',
      onSelect: () => {
        setIsQuickActionsOpen(false);
        onOpenAddExpense();
      },
    },
    {
      id: 'custody',
      label: 'Proponer cambio de custodia',
      subtitle: 'Ajustar horario o lugar de entrega',
      Icon: CalendarClock,
      iconBgClass:
        'bg-[#E0F2FE] dark:bg-[#163A59]/75 text-[#0369A1] dark:text-[#7DD3FC]',
      onSelect: () => {
        setIsQuickActionsOpen(false);
        if (onQuickProposeCustody) {
          onQuickProposeCustody();
        } else {
          onNavigate('calendario');
        }
      },
    },
    {
      id: 'task',
      label: 'Agregar pendiente',
      subtitle: 'Nueva tarea del hogar o escuela',
      Icon: ListChecks,
      iconBgClass:
        'bg-[#E0E7FF] dark:bg-[#23326B]/75 text-[#3730A3] dark:text-[#A5B4FC]',
      onSelect: () => {
        setIsQuickActionsOpen(false);
        if (onQuickAddTask) {
          onQuickAddTask();
        } else {
          onNavigate('tareas');
        }
      },
    },
    {
      id: 'diary',
      label: 'Guardar recuerdo',
      subtitle: 'Logro o momento en el Diario',
      Icon: BookHeart,
      iconBgClass:
        'bg-[#EBF2FF] dark:bg-[#1D355C]/80 text-[#1E3A8A] dark:text-[#BFDBFE]',
      onSelect: () => {
        setIsQuickActionsOpen(false);
        if (onQuickAddDiary) {
          onQuickAddDiary();
        } else {
          onNavigate('diario');
        }
      },
    },
    {
      id: 'message',
      label: 'Mensaje a Carlos',
      subtitle: 'Escribir con tono respetuoso',
      Icon: MessageCircleHeart,
      iconBgClass:
        'bg-[#E0F2FE] dark:bg-[#18385C]/80 text-[#1E40AF] dark:text-[#93C5FD]',
      onSelect: () => {
        triggerAndroidHaptic('tap');
        setIsQuickActionsOpen(false);
        if (onQuickNewMessage) {
          onQuickNewMessage();
        } else {
          onNavigate('mensajes');
        }
      },
    },
    ...(onOpenEmergencyKit
      ? [
          {
            id: 'emergency',
            label: 'Emergencia y Botiquín',
            subtitle: 'Pediatra, alergias y llamada 911',
            Icon: HeartPulse,
            iconBgClass:
              'bg-[#FFF0EB] dark:bg-[#4A1D15]/85 text-[#C2410C] dark:text-[#FFA28B]',
            onSelect: () => {
              triggerAndroidHaptic('warning');
              setIsQuickActionsOpen(false);
              onOpenEmergencyKit();
            },
          },
        ]
      : []),
  ];

  const isFabActive = isQuickActionsOpen || isAddExpenseOpen;

  const handleToggleFab = () => {
    triggerAndroidHaptic('tap');
    if (showFirstTimeHint) onDismissHint?.();
    if (isAddExpenseOpen) {
      onOpenAddExpense();
      return;
    }
    setIsQuickActionsOpen((prev) => !prev);
  };

  const layoutTransition = reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED;

  const renderDestination = (dest: NavDestination) => {
    const active = isActiveDestination(dest.id);
    const Icon = dest.Icon;
    const isMessages = dest.id === 'mensajes';

    // Smoothly vary icon scale by active state and navigation style
    const targetIconScale = reduced
      ? 1
      : isFloatingBubble
        ? active
          ? 1.14
          : 0.94
        : isCompactEdge
          ? active
            ? 1.08
            : 0.96
          : isExpanding
            ? active
              ? 0.96
              : 1.02
            : isEdge
              ? active
                ? 1.06
                : 0.95
              : active
                ? 1.02
                : 1;

    const targetButtonScale = reduced
      ? 1
      : isFloatingBubble
        ? active
          ? 1.05
          : 0.97
        : 1;

    const horizontalActiveLayout = isExpanding || isSplit;

    const buttonSizingClass = isCompactEdge
      ? active
        ? 'h-[46px] min-h-[46px] pl-3.5 pr-3 rounded-full shadow-[0_8px_20px_rgba(30,58,138,0.28)] dark:shadow-[0_8px_22px_rgba(0,0,0,0.48)]'
        : 'w-[46px] h-[46px] min-w-[46px] min-h-[46px] px-0 rounded-full bg-white dark:bg-[#111E36] border border-[#1E3A8A]/14 dark:border-[#93C5FD]/20 shadow-[0_6px_16px_rgba(30,58,138,0.12)] dark:shadow-[0_6px_18px_rgba(0,0,0,0.42)]'
      : isFloatingBubble
        ? active
          ? 'flex-[1.55] min-w-[48px] min-h-[48px] px-2.5'
          : 'flex-1 min-w-[44px] min-h-[48px] px-1'
        : isExpanding
          ? active
            ? 'flex-[2.05] min-w-[44px] min-h-[48px] px-3'
            : 'flex-1 min-w-[44px] min-h-[48px] px-1'
          : isSplit
            ? active
              ? 'flex-[1.7] min-w-[44px] min-h-[48px] px-2.5'
              : 'flex-1 min-w-[44px] min-h-[48px] px-1'
            : 'flex-1 min-w-[44px] min-h-[48px] px-1';

    const buttonColorClass =
      (isExpanding || isFloatingBubble || isCompactEdge) && active
        ? 'text-white'
        : active
          ? 'text-[var(--theme-accent)]'
          : 'text-[var(--theme-nav-inactive)] hover:text-[var(--theme-accent-strong)]';

    return (
      <motion.button
        key={dest.id}
        layout={!reduced}
        layoutId={reduced ? undefined : `bottom-nav-item-${dest.id}`}
        animate={{ scale: targetButtonScale }}
        transition={
          reduced
            ? REDUCED_FADE_TRANSITION
            : {
                layout: SPRING_SHARED,
                scale: SPRING_SOFT,
              }
        }
        type="button"
        onClick={() => handlePressDestination(dest.id)}
        aria-label={dest.ariaLabel}
        aria-current={active && dest.id !== 'mas' ? 'page' : undefined}
        className={`relative ${buttonSizingClass} flex ${
          isCompactEdge
            ? 'flex-row-reverse gap-2 overflow-hidden'
            : horizontalActiveLayout
              ? 'flex-row gap-1.5'
              : 'flex-col gap-0.5'
        } items-center justify-center rounded-full ${
          reduced ? 'transition-colors duration-100' : 'press-spring transition-colors duration-150'
        } cursor-pointer focus-visible:outline-2 focus-visible:outline-[#1E3A8A] dark:focus-visible:outline-[#93C5FD] ${buttonColorClass}`}
      >
        {/* Active Indicator adapted to each minimalist style */}
        {active &&
          (isEdge ? (
            <motion.span
              layoutId={reduced ? undefined : 'bottom-nav-active-indicator'}
              animate={reduced ? undefined : { x: pillGestureShift }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      layout: SPRING_NAV,
                      x: { type: 'spring', stiffness: 580, damping: 40, mass: 0.5 },
                    }
              }
              aria-hidden="true"
              className="absolute top-0 left-2.5 right-2.5 h-[3px] rounded-b-full bg-[#1E3A8A] dark:bg-[#93C5FD]"
            />
          ) : isFloatingBubble ? (
            <motion.span
              layoutId={reduced ? undefined : 'bottom-nav-active-indicator'}
              initial={reduced ? false : { scale: 0.84 }}
              animate={reduced ? undefined : { scale: 1, x: pillGestureShift }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      layout: SPRING_SOFT,
                      scale: SPRING_SOFT,
                      x: { type: 'spring', stiffness: 560, damping: 38, mass: 0.5 },
                    }
              }
              aria-hidden="true"
              className="absolute inset-0.5 rounded-full bg-[#1E3A8A] dark:bg-[#1D4ED8] shadow-[0_6px_16px_rgba(30,58,138,0.28)] z-0"
            />
          ) : isCompactEdge ? (
            <motion.span
              layoutId={reduced ? undefined : 'bottom-nav-active-indicator'}
              transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_NAV}
              aria-hidden="true"
              className="absolute inset-0 rounded-full bg-[#1E3A8A] dark:bg-[#1D4ED8] border border-white/15 dark:border-[#93C5FD]/30 z-0"
            />
          ) : (
            <motion.span
              layoutId={reduced ? undefined : 'bottom-nav-active-indicator'}
              animate={reduced ? undefined : { x: pillGestureShift }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      layout: SPRING_NAV,
                      x: { type: 'spring', stiffness: 580, damping: 40, mass: 0.5 },
                    }
              }
              aria-hidden="true"
              className={
                isExpanding
                  ? 'absolute inset-1 rounded-full bg-[#1E3A8A]/92 dark:bg-[#1D4ED8]/90 border border-white/20 dark:border-[#93C5FD]/35 shadow-[0_4px_14px_rgba(30,58,138,0.26)] z-0'
                  : 'absolute inset-1 rounded-2xl ui-nav-active-pill z-0'
              }
            />
          ))}

        {/* Icon with smooth size & position morphing across style switches */}
        <motion.span
          layout={!reduced ? 'position' : false}
          layoutId={reduced ? undefined : `bottom-nav-icon-${dest.id}`}
          animate={{ scale: targetIconScale }}
          transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SOFT}
          className="relative z-10 inline-flex items-center justify-center shrink-0"
        >
          <Icon
            className="w-[21px] h-[21px] shrink-0"
            strokeWidth={active ? 2.35 : 1.85}
          />
          {isMessages && unreadMessages > 0 && (
            <span className="absolute -top-1.5 -right-2 min-w-[16px] h-[16px] px-1 rounded-full bg-[#B45309] text-white text-[10px] font-bold flex items-center justify-center tabular-nums ring-2 ring-white dark:ring-[#111E36]">
              {unreadMessages}
            </span>
          )}
        </motion.span>

        {/* Active-only label: horizontal slide expansion inside compact-edge pill, inline reveal for bottom styles */}
        <AnimatePresence mode="popLayout" initial={false}>
          {active && isCompactEdge && (
            <motion.span
              key={`edge-label-${dest.id}`}
              layout={!reduced ? 'position' : false}
              initial={reduced ? { opacity: 0 } : { opacity: 0, x: 12 }}
              animate={{ opacity: 1, x: 0 }}
              exit={reduced ? { opacity: 0 } : { opacity: 0, x: 8 }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      duration: MOTION_TOKENS.durations.screen,
                      ease: EASE_EMPHATIC,
                    }
              }
              className="relative z-10 font-display font-bold text-[0.75rem] leading-none tracking-[-0.01em] whitespace-nowrap shrink-0 text-white"
            >
              {dest.label}
            </motion.span>
          )}
          {active && !isCompactEdge && (
            <motion.span
              key={`label-${dest.id}`}
              layout={!reduced ? 'position' : false}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      layout: SPRING_SHARED,
                      duration: 0.18,
                      ease: EASE_OUT_SOFT,
                    }
              }
              initial={
                reduced
                  ? { opacity: 0 }
                  : horizontalActiveLayout
                    ? { opacity: 0, x: -4 }
                    : isFloatingBubble
                      ? { opacity: 0, scale: 0.88 }
                      : { opacity: 0, y: 3 }
              }
              animate={{ opacity: 1, x: 0, y: 0, scale: 1 }}
              exit={
                reduced
                  ? { opacity: 0 }
                  : horizontalActiveLayout
                    ? { opacity: 0, x: -4 }
                    : isFloatingBubble
                      ? { opacity: 0, scale: 0.88 }
                      : { opacity: 0, y: 3 }
              }
              className={`relative z-10 font-display font-bold leading-none whitespace-nowrap shrink-0 ${
                horizontalActiveLayout
                  ? 'text-[0.74rem] tracking-[-0.01em]'
                  : isFloatingBubble
                    ? 'text-[0.64rem] tracking-[-0.01em] mt-0.5 text-white'
                    : 'text-[0.65rem] tracking-[-0.01em] mt-0.5'
              }`}
            >
              {dest.label}
            </motion.span>
          )}
        </AnimatePresence>
      </motion.button>
    );
  };

  const fabHintPositionClass = isCompactEdge
    ? 'right-[calc(100%+12px)] top-1/2 -translate-y-1/2'
    : isSplit || isExpanding || isFloatingBubble
      ? 'bottom-[calc(100%+12px)] right-0'
      : 'bottom-[calc(100%+12px)] left-1/2 -translate-x-1/2';

  const fabHintArrowClass = isCompactEdge
    ? '-right-1.5 top-1/2 -translate-y-1/2 border-t border-r'
    : isSplit || isExpanding || isFloatingBubble
      ? '-bottom-1.5 right-5 border-r border-b'
      : '-bottom-1.5 left-1/2 -translate-x-1/2 border-r border-b';

  const fabDimensionsClass =
    isSplit || isFloatingBubble
      ? 'w-[54px] h-[54px] rounded-full'
      : isCentered
        ? 'w-[48px] h-[48px] rounded-2xl'
        : isCompactEdge
          ? 'w-[46px] h-[46px] rounded-full'
          : 'w-[48px] h-[48px] rounded-full';

  const fabMenuPositionClass = isCompactEdge
    ? 'right-[calc(100%+12px)] bottom-0'
    : isSplit || isExpanding || isFloatingBubble
      ? 'bottom-[calc(100%+14px)] right-0'
      : 'bottom-[calc(100%+14px)] left-1/2 -translate-x-1/2';

  const renderFab = () => (
    <motion.div
      key="fab-action-slot"
      layout={!reduced}
      layoutId={reduced ? undefined : 'bottom-nav-fab-slot'}
      transition={layoutTransition}
      className={`relative z-20 flex items-center justify-center shrink-0 ${
        isCentered || isEdge
          ? 'px-1'
          : isExpanding
            ? 'pl-1 pr-0.5'
            : isCompactEdge
              ? 'pt-1'
              : ''
      }`}
    >
      {/* Frosted-Glass Quick Actions Floating Menu anchored to the + FAB */}
      <AnimatePresence>
        {isQuickActionsOpen && (
          <motion.div
            key="fab-quick-actions-menu"
            role="menu"
            aria-label="Acciones rápidas"
            initial={
              reduced
                ? { opacity: 0 }
                : isCompactEdge
                  ? { opacity: 0, x: 10, scale: 0.94 }
                  : { opacity: 0, y: 12, scale: 0.94 }
            }
            animate={{ opacity: 1, x: 0, y: 0, scale: 1 }}
            exit={
              reduced
                ? { opacity: 0 }
                : isCompactEdge
                  ? { opacity: 0, x: 8, scale: 0.96 }
                  : { opacity: 0, y: 8, scale: 0.96 }
            }
            transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SOFT}
            style={{
              transformOrigin: isCompactEdge
                ? 'right bottom'
                : isSplit || isExpanding || isFloatingBubble
                  ? 'right bottom'
                  : 'center bottom',
            }}
            className={`absolute ${fabMenuPositionClass} z-40 w-[276px] max-w-[calc(100vw-2rem)] ui-glass-fab-menu rounded-3xl p-2 space-y-1`}
          >
            <div className="px-3 pt-1.5 pb-1 flex items-center justify-between gap-2">
              <span className="type-section-label text-[#1E3A8A] dark:text-[#93C5FD]">
                Acciones rápidas
              </span>
              <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                {quickActions.length} accesos
              </span>
            </div>

            {quickActions.map((action, idx) => {
              const ActionIcon = action.Icon;
              return (
                <motion.button
                  key={action.id}
                  type="button"
                  role="menuitem"
                  initial={reduced ? false : { opacity: 0, y: 6 }}
                  animate={{ opacity: 1, y: 0 }}
                  transition={
                    reduced
                      ? REDUCED_FADE_TRANSITION
                      : {
                          duration: 0.2,
                          delay: Math.min(idx * 0.032, 0.14),
                          ease: EASE_OUT_SOFT,
                        }
                  }
                  onClick={action.onSelect}
                  className="press-spring w-full min-h-[52px] px-2.5 py-2 rounded-2xl flex items-center gap-3 text-left hover:bg-[#1E3A8A]/8 dark:hover:bg-[#93C5FD]/14 active:bg-[#1E3A8A]/12 dark:active:bg-[#93C5FD]/20 transition-colors cursor-pointer focus-visible:outline-2 focus-visible:outline-[#1E3A8A] dark:focus-visible:outline-[#93C5FD]"
                >
                  <span
                    className={`w-9 h-9 rounded-xl ${action.iconBgClass} flex items-center justify-center shrink-0 border border-[#1E3A8A]/10 dark:border-[#93C5FD]/20`}
                  >
                    <ActionIcon className="w-[18px] h-[18px]" aria-hidden="true" />
                  </span>
                  <span className="min-w-0 flex-1">
                    <span className="block font-display font-bold text-[0.875rem] leading-tight text-[#1A242D] dark:text-[#F4F1EA]">
                      {action.label}
                    </span>
                    <span className="block text-[0.75rem] leading-snug text-[#465363] dark:text-[#B8C9DF] mt-0.5 truncate">
                      {action.subtitle}
                    </span>
                  </span>
                </motion.button>
              );
            })}
          </motion.div>
        )}
      </AnimatePresence>

      {/* Discreet First-Time Hint Bubble anchored accurately to the + button in all 6 styles */}
      <AnimatePresence>
        {showFirstTimeHint && !isFabActive && (
          <motion.div
            key="fab-first-time-hint"
            initial={
              reduced
                ? { opacity: 0 }
                : isCompactEdge
                  ? { opacity: 0, x: 8, scale: 0.96 }
                  : { opacity: 0, y: 6, scale: 0.96 }
            }
            animate={{ opacity: 1, x: 0, y: 0, scale: 1 }}
            exit={
              reduced
                ? { opacity: 0 }
                : isCompactEdge
                  ? { opacity: 0, x: 6, scale: 0.96 }
                  : { opacity: 0, y: 4, scale: 0.96 }
            }
            transition={
              reduced
                ? REDUCED_FADE_TRANSITION
                : {
                    duration: 0.26,
                    delay: 0.35,
                    ease: EASE_OUT_SOFT,
                  }
            }
            className={`pointer-events-none absolute ${fabHintPositionClass} z-30`}
          >
            <div className={reduced ? '' : 'animate-hint-bob'}>
              <button
                type="button"
                onClick={onDismissHint}
                aria-label="Acciones rápidas: gastos, tareas y más. Toca para ocultar esta pista."
                className="pointer-events-auto relative bg-[#1E3A8A] dark:bg-[#1E40AF] text-white border border-white/15 dark:border-[#93C5FD]/35 shadow-[0_10px_24px_rgba(30,58,138,0.28)] dark:shadow-[0_10px_26px_rgba(0,0,0,0.5)] rounded-2xl px-3.5 py-2.5 type-label whitespace-nowrap max-w-[calc(100vw-5rem)] flex items-center gap-1.5 press-spring cursor-pointer"
              >
                <Sparkles className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
                <span>Acciones rápidas: gastos, tareas y más</span>
                <span
                  aria-hidden="true"
                  className={`absolute ${fabHintArrowClass} w-3 h-3 rotate-45 bg-[#1E3A8A] dark:bg-[#1E40AF] border-white/15 dark:border-[#93C5FD]/35`}
                />
              </button>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      <div className="relative flex items-center justify-center">
        {!isFabActive && !reduced && (
          <span
            aria-hidden="true"
            className={`pointer-events-none absolute inset-0 ${
              isCentered ? 'rounded-2xl' : 'rounded-full'
            } bg-[#2563EB]/35 dark:bg-[#60A5FA]/35 animate-fab-pulse`}
          />
        )}
        <HapticButton
          buttonRef={fabButtonRef}
          settleTone="forest"
          type="button"
          onClick={handleToggleFab}
          aria-label={isQuickActionsOpen ? 'Cerrar acciones rápidas' : 'Acciones rápidas'}
          aria-expanded={isFabActive}
          aria-haspopup="menu"
          title={isQuickActionsOpen ? 'Cerrar acciones rápidas' : 'Acciones rápidas'}
          className={`relative ${fabDimensionsClass} min-w-[46px] min-h-[46px] text-white flex items-center justify-center cursor-pointer focus-visible:outline-2 focus-visible:outline-[#1E3A8A] dark:focus-visible:outline-[#93C5FD] ${
            isFabActive ? 'ui-fab-ocean-open' : 'ui-fab-ocean'
          }`}
        >
          <Plus
            className={`w-[22px] h-[22px] ${
              reduced
                ? ''
                : 'transition-transform duration-300 ease-[cubic-bezier(0.34,1.56,0.64,1)]'
            } ${isFabActive ? 'rotate-45' : 'rotate-0'}`}
            strokeWidth={2.6}
          />
        </HapticButton>
      </div>
    </motion.div>
  );

  const leftDestinations = DESTINATIONS.slice(0, 2);
  const rightDestinations = DESTINATIONS.slice(2);

  return (
    <LayoutGroup id="bottom-nav-morph">
      {/* Dismissible soft scrim behind the BottomNav & Quick Actions menu */}
      <AnimatePresence>
        {isQuickActionsOpen && (
          <motion.div
            key="fab-quick-actions-scrim"
            aria-hidden="true"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={
              reduced ? REDUCED_FADE_TRANSITION : { duration: 0.18, ease: EASE_OUT_SOFT }
            }
            onClick={() => setIsQuickActionsOpen(false)}
            className="fixed inset-0 z-[25] bg-[#08101E]/24 dark:bg-black/48 backdrop-blur-[2px]"
          />
        )}
      </AnimatePresence>

      {isCompactEdge ? (
        <motion.div
          layout={!reduced ? 'position' : false}
          transition={layoutTransition}
          className="absolute inset-y-0 right-0 z-30 pointer-events-none pr-1.5"
        >
          <div className="sticky top-[30dvh] flex justify-end">
            <motion.nav
              layout={!reduced}
              layoutId={reduced ? undefined : 'bottom-nav-surface'}
              transition={layoutTransition}
              aria-label="Navegación principal"
              className="pointer-events-auto flex flex-col items-end gap-1.5"
            >
              {DESTINATIONS.map(renderDestination)}
              {renderFab()}
            </motion.nav>
          </div>
        </motion.div>
      ) : (
        <motion.div
          layout={!reduced ? 'position' : false}
          transition={layoutTransition}
          className={`fixed left-0 right-0 z-30 pointer-events-none ${
            isEdge
              ? 'bottom-0 px-0'
              : isFloatingBubble
                ? 'bottom-5 px-3.5'
                : 'bottom-3 px-3'
          }`}
        >
          <div
            className={`${
              isEdge ? 'max-w-[430px]' : 'max-w-[406px]'
            } mx-auto pointer-events-auto relative`}
          >
            {isSplit || isFloatingBubble ? (
              <div className="flex items-center gap-2.5">
                <motion.nav
                  layout={!reduced}
                  layoutId={reduced ? undefined : 'bottom-nav-surface'}
                  transition={layoutTransition}
                  aria-label="Navegación principal"
                  className={
                    isFloatingBubble
                      ? 'flex-1 min-w-0 ui-glass-nav rounded-full px-2 py-1.5 flex items-center justify-between gap-1 transition-colors'
                      : 'flex-1 min-w-0 ui-glass-nav rounded-full px-1.5 py-1.5 flex items-center justify-between gap-0.5 transition-colors'
                  }
                >
                  {DESTINATIONS.map(renderDestination)}
                </motion.nav>
                {renderFab()}
              </div>
            ) : (
              <motion.nav
                layout={!reduced}
                layoutId={reduced ? undefined : 'bottom-nav-surface'}
                transition={layoutTransition}
                aria-label="Navegación principal"
                className={`ui-glass-nav flex items-center justify-between transition-colors ${
                  isEdge
                    ? 'rounded-none border-x-0 border-b-0 px-2 pt-1.5 pb-2.5 gap-0.5'
                    : isExpanding
                      ? 'rounded-full px-1.5 py-1.5 gap-0.5'
                      : 'rounded-3xl px-2 py-1.5 gap-0.5'
                }`}
              >
                {isCentered || isEdge ? (
                  <>
                    {leftDestinations.map(renderDestination)}
                    {renderFab()}
                    {rightDestinations.map(renderDestination)}
                  </>
                ) : (
                  <>
                    {DESTINATIONS.map(renderDestination)}
                    {renderFab()}
                  </>
                )}
              </motion.nav>
            )}
          </div>
        </motion.div>
      )}
    </LayoutGroup>
  );
}
