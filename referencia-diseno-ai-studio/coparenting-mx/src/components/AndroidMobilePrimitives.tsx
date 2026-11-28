import {
  Check,
  Delete,
  Droplets,
  RefreshCw,
  RotateCcw,
  type LucideIcon,
} from 'lucide-react';
import {
  AnimatePresence,
  motion,
  useMotionValue,
  useTransform,
  type PanInfo,
} from 'motion/react';
import {
  useEffect,
  useRef,
  useState,
  type ReactNode,
  type TouchEvent as ReactTouchEvent,
} from 'react';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import {
  EASE_OUT_SOFT,
  REDUCED_FADE_TRANSITION,
  SPRING_FAST,
  SPRING_SOFT,
  usePrefersReducedMotion,
} from './MotionPrimitives';

/* ============================================================
   1. PullToRefreshContainer — Android 1-Hand Liquid Glass Droplet Pull-to-Refresh
   ============================================================ */
interface PullToRefreshContainerProps {
  onRefresh: () => void;
  refreshLabel?: string;
  children: ReactNode;
}

export function PullToRefreshContainer({
  onRefresh,
  refreshLabel = 'Actualizando datos...',
  children,
}: PullToRefreshContainerProps) {
  const reduced = usePrefersReducedMotion();
  const [pullDistance, setPullDistance] = useState(0);
  const [isRefreshing, setIsRefreshing] = useState(false);
  const startYRef = useRef<number | null>(null);
  const hapticFiredRef = useRef(false);
  const refreshTimerRef = useRef<number | null>(null);

  const THRESHOLD = 66;
  const MAX_PULL = 104;

  useEffect(() => {
    return () => {
      if (refreshTimerRef.current) window.clearTimeout(refreshTimerRef.current);
    };
  }, []);

  const handleTouchStart = (e: ReactTouchEvent<HTMLDivElement>) => {
    if (isRefreshing || e.touches.length !== 1) return;
    if (window.scrollY > 4) {
      startYRef.current = null;
      return;
    }
    startYRef.current = e.touches[0].clientY;
    hapticFiredRef.current = false;
  };

  const handleTouchMove = (e: ReactTouchEvent<HTMLDivElement>) => {
    if (startYRef.current === null || isRefreshing) return;
    const dy = e.touches[0].clientY - startYRef.current;
    if (dy <= 0 || window.scrollY > 4) {
      if (pullDistance > 0) setPullDistance(0);
      return;
    }
    const damped = Math.min(MAX_PULL, Math.pow(dy, 0.84));
    setPullDistance(damped);

    if (damped >= THRESHOLD && !hapticFiredRef.current) {
      hapticFiredRef.current = true;
      triggerAndroidHaptic('tap');
    }
  };

  const handleTouchEnd = () => {
    if (startYRef.current === null) return;
    startYRef.current = null;

    if (pullDistance >= THRESHOLD && !isRefreshing) {
      triggerAndroidHaptic('refresh');
      setIsRefreshing(true);
      setPullDistance(58);
      if (refreshTimerRef.current) window.clearTimeout(refreshTimerRef.current);
      refreshTimerRef.current = window.setTimeout(() => {
        onRefresh();
        setIsRefreshing(false);
        setPullDistance(0);
      }, reduced ? 240 : 620);
    } else {
      setPullDistance(0);
    }
  };

  const progress = Math.min(1, pullDistance / THRESHOLD);
  const visible = pullDistance > 6 || isRefreshing;

  return (
    <div
      onTouchStart={handleTouchStart}
      onTouchMove={handleTouchMove}
      onTouchEnd={handleTouchEnd}
      onTouchCancel={() => {
        startYRef.current = null;
        if (!isRefreshing) setPullDistance(0);
      }}
      className="relative"
    >
      {/* Sculpted Liquid Glass Water-Droplet Pull Indicator */}
      <AnimatePresence>
        {visible && (
          <motion.div
            key="liquid-pull-indicator"
            initial={{ opacity: 0, y: -16 }}
            animate={{
              opacity: Math.max(0.25, progress),
              y: Math.min(20, pullDistance * 0.28),
            }}
            exit={{ opacity: 0, y: -18 }}
            transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_FAST}
            role="status"
            aria-live="polite"
            className="pointer-events-none sticky top-3 z-30 flex justify-center h-0 overflow-visible"
          >
            <div className="h-11 px-4 rounded-full ui-glass-nav inline-flex items-center gap-2.5 text-[#1E3A8A] dark:text-[#BFDBFE] shadow-lg">
              <span
                className="w-7 h-7 rounded-full bg-[#1D4ED8]/14 dark:bg-[#93C5FD]/18 flex items-center justify-center shrink-0"
                style={{
                  transform: reduced
                    ? undefined
                    : `scale(${0.82 + progress * 0.24}) rotate(${isRefreshing ? 0 : progress * 180}deg)`,
                }}
              >
                {isRefreshing ? (
                  <RefreshCw
                    className={`w-4 h-4 text-[#1D4ED8] dark:text-[#93C5FD] ${
                      reduced ? '' : 'animate-spin'
                    }`}
                  />
                ) : (
                  <Droplets className="w-4 h-4 text-[#1D4ED8] dark:text-[#93C5FD]" />
                )}
              </span>
              <span className="type-label whitespace-nowrap">
                {isRefreshing
                  ? refreshLabel
                  : progress >= 1
                    ? 'Suelta para actualizar'
                    : 'Jala para actualizar'}
              </span>
            </div>
          </motion.div>
        )}
      </AnimatePresence>

      <div
        style={
          reduced || pullDistance === 0
            ? undefined
            : {
                transform: `translate3d(0, ${Math.round(pullDistance * 0.45)}px, 0)`,
                transition: isRefreshing
                  ? 'transform 220ms cubic-bezier(0.22, 1, 0.36, 1)'
                  : 'none',
              }
        }
      >
        {children}
      </div>
    </div>
  );
}

/* ============================================================
   2. SwipeActionRow — Android One-Handed Swipe-to-Action Card Wrapper
   ============================================================ */
export interface SwipeSideAction {
  label: string;
  Icon: LucideIcon;
  tone: 'blue' | 'coral' | 'amber';
  onTrigger: () => void;
  disabled?: boolean;
}

interface SwipeActionRowProps {
  rightSwipeAction?: SwipeSideAction; // Dragging card right → reveals left-side positive liquid action
  leftSwipeAction?: SwipeSideAction;  // Dragging card left → reveals right-side secondary/reject action
  borderRadiusClass?: string;
  children: ReactNode;
}

const SWIPE_TONE_CLASSES: Record<SwipeSideAction['tone'], string> = {
  blue: 'bg-gradient-to-r from-[#1D4ED8]/88 via-[#2563EB]/82 to-[#3B82F6]/75 text-white',
  coral: 'bg-gradient-to-l from-[#C2410C]/88 via-[#EA580C]/82 to-[#F97316]/74 text-white',
  amber: 'bg-gradient-to-l from-[#B45309]/88 via-[#D97706]/82 to-[#F59E0B]/74 text-white',
};

export function SwipeActionRow({
  rightSwipeAction,
  leftSwipeAction,
  borderRadiusClass = 'rounded-[24px]',
  children,
}: SwipeActionRowProps) {
  const reduced = usePrefersReducedMotion();
  const x = useMotionValue(0);
  const hapticThresholdRef = useRef<'none' | 'left' | 'right'>('none');

  const canSwipeRight = Boolean(rightSwipeAction && !rightSwipeAction.disabled);
  const canSwipeLeft = Boolean(leftSwipeAction && !leftSwipeAction.disabled);
  const canDrag = !reduced && (canSwipeRight || canSwipeLeft);

  const rightActionOpacity = useTransform(x, [12, 74], [0, 1]);
  const rightActionScale = useTransform(x, [12, 82], [0.85, 1.05]);
  const leftActionOpacity = useTransform(x, [-12, -74], [0, 1]);
  const leftActionScale = useTransform(x, [-12, -82], [0.85, 1.05]);

  const TRIGGER_PX = 76;

  const handleDrag = (_: MouseEvent | TouchEvent | PointerEvent, info: PanInfo) => {
    if (canSwipeRight && info.offset.x >= TRIGGER_PX) {
      if (hapticThresholdRef.current !== 'right') {
        hapticThresholdRef.current = 'right';
        triggerAndroidHaptic('tap');
      }
    } else if (canSwipeLeft && info.offset.x <= -TRIGGER_PX) {
      if (hapticThresholdRef.current !== 'left') {
        hapticThresholdRef.current = 'left';
        triggerAndroidHaptic('tap');
      }
    } else {
      hapticThresholdRef.current = 'none';
    }
  };

  const handleDragEnd = (_: MouseEvent | TouchEvent | PointerEvent, info: PanInfo) => {
    hapticThresholdRef.current = 'none';
    if (canSwipeRight && (info.offset.x >= TRIGGER_PX || info.velocity.x > 460)) {
      triggerAndroidHaptic('confirm');
      rightSwipeAction?.onTrigger();
    } else if (canSwipeLeft && (info.offset.x <= -TRIGGER_PX || info.velocity.x < -460)) {
      triggerAndroidHaptic('warning');
      leftSwipeAction?.onTrigger();
    }
  };

  if (!canDrag) {
    return <>{children}</>;
  }

  return (
    <div
      data-no-swipe="true"
      className={`relative overflow-hidden ${borderRadiusClass}`}
    >
      {/* Revealed Liquid Action Layer behind card */}
      <div
        aria-hidden="true"
        className={`absolute inset-0 flex items-center justify-between ${borderRadiusClass} overflow-hidden pointer-events-none`}
      >
        {canSwipeRight && rightSwipeAction ? (
          <motion.div
            style={{ opacity: rightActionOpacity }}
            className={`absolute inset-0 flex items-center justify-start px-5 ${SWIPE_TONE_CLASSES[rightSwipeAction.tone]} backdrop-blur-xl`}
          >
            <motion.div
              style={{ scale: rightActionScale }}
              className="flex items-center gap-2 font-display font-bold text-[0.875rem]"
            >
              <span className="w-9 h-9 rounded-full bg-white/22 border border-white/40 flex items-center justify-center">
                <rightSwipeAction.Icon className="w-4 h-4" />
              </span>
              <span>{rightSwipeAction.label}</span>
            </motion.div>
          </motion.div>
        ) : null}

        {canSwipeLeft && leftSwipeAction ? (
          <motion.div
            style={{ opacity: leftActionOpacity }}
            className={`absolute inset-0 flex items-center justify-end px-5 ${SWIPE_TONE_CLASSES[leftSwipeAction.tone]} backdrop-blur-xl`}
          >
            <motion.div
              style={{ scale: leftActionScale }}
              className="flex items-center gap-2 font-display font-bold text-[0.875rem]"
            >
              <span>{leftSwipeAction.label}</span>
              <span className="w-9 h-9 rounded-full bg-white/22 border border-white/40 flex items-center justify-center">
                <leftSwipeAction.Icon className="w-4 h-4" />
              </span>
            </motion.div>
          </motion.div>
        ) : null}
      </div>

      {/* Foreground Draggable Card */}
      <motion.div
        style={{ x, touchAction: 'pan-y' }}
        drag="x"
        dragDirectionLock
        dragConstraints={{
          left: canSwipeLeft ? -118 : 0,
          right: canSwipeRight ? 118 : 0,
        }}
        dragElastic={0.18}
        dragSnapToOrigin
        onDrag={handleDrag}
        onDragEnd={handleDragEnd}
        className="relative z-10"
      >
        {children}
      </motion.div>
    </div>
  );
}

/* ============================================================
   3. NumericAmountKeypad — Fast Thumb-Zone On-Screen Keypad (<5s entry)
   ============================================================ */
interface NumericAmountKeypadProps {
  value: string;
  onChange: (nextValue: string) => void;
  maxValue?: number;
  quickIncrements?: number[];
}

export function NumericAmountKeypad({
  value,
  onChange,
  maxValue = 999999,
  quickIncrements = [100, 500, 1000],
}: NumericAmountKeypadProps) {
  const numericCurrent = Math.max(0, Math.round(Number(value.replace(/[^0-9.]/g, '')) || 0));

  const appendDigit = (digit: string) => {
    triggerAndroidHaptic('key');
    const clean = value.replace(/[^0-9]/g, '');
    if (clean.length >= 6) return;
    const combined = clean === '0' ? digit : `${clean}${digit}`;
    const num = Number(combined);
    if (num > maxValue) return;
    onChange(combined);
  };

  const handleBackspace = () => {
    triggerAndroidHaptic('key');
    const clean = value.replace(/[^0-9]/g, '');
    onChange(clean.slice(0, -1));
  };

  const handleClear = () => {
    triggerAndroidHaptic('tap');
    onChange('');
  };

  const handleQuickAdd = (delta: number) => {
    triggerAndroidHaptic('tap');
    const next = Math.min(maxValue, numericCurrent + delta);
    onChange(String(next));
  };

  const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9'];

  return (
    <div className="space-y-2.5" aria-label="Teclado numérico rápido">
      {/* Quick-increment thumb chips (+$100, +$500, +$1,000) */}
      <div className="grid grid-cols-3 gap-2">
        {quickIncrements.map((inc) => (
          <button
            key={inc}
            type="button"
            onClick={() => handleQuickAdd(inc)}
            className="press-spring min-h-[42px] rounded-2xl ui-glass-btn-secondary font-display font-bold text-[0.84rem] tabular-nums flex items-center justify-center cursor-pointer"
          >
            +${inc.toLocaleString('es-MX')}
          </button>
        ))}
      </div>

      {/* 3x4 Android Material-Liquid Keypad */}
      <div className="grid grid-cols-3 gap-2">
        {keys.map((digit) => (
          <button
            key={digit}
            type="button"
            onClick={() => appendDigit(digit)}
            className="press-spring min-h-[48px] rounded-2xl ui-surface-muted font-display font-bold text-[1.125rem] text-[#0B1526] dark:text-white tabular-nums flex items-center justify-center active:bg-[#1D4ED8]/18 dark:active:bg-[#93C5FD]/22 cursor-pointer"
          >
            {digit}
          </button>
        ))}
        <button
          type="button"
          onClick={handleClear}
          aria-label="Limpiar monto"
          className="press-spring min-h-[48px] rounded-2xl ui-surface-muted font-display font-bold text-[0.85rem] text-[#465363] dark:text-[#C8D9EF] flex items-center justify-center gap-1 cursor-pointer"
        >
          <RotateCcw className="w-4 h-4" />
          <span>Limpiar</span>
        </button>
        <button
          type="button"
          onClick={() => appendDigit('0')}
          className="press-spring min-h-[48px] rounded-2xl ui-surface-muted font-display font-bold text-[1.125rem] text-[#0B1526] dark:text-white tabular-nums flex items-center justify-center active:bg-[#1D4ED8]/18 dark:active:bg-[#93C5FD]/22 cursor-pointer"
        >
          0
        </button>
        <button
          type="button"
          onClick={handleBackspace}
          aria-label="Borrar último dígito"
          className="press-spring min-h-[48px] rounded-2xl ui-surface-muted text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center cursor-pointer"
        >
          <Delete className="w-5 h-5" />
        </button>
      </div>
    </div>
  );
}

/* ============================================================
   4. LiquidContextMenu — Floating Liquid Glass Long-Press Quick Menu
   ============================================================ */
export interface ContextMenuItem {
  id: string;
  label: string;
  subtitle?: string;
  Icon: LucideIcon;
  tone?: 'default' | 'primary' | 'danger';
  onSelect: () => void;
}

interface LiquidContextMenuProps {
  open: boolean;
  title: string;
  subtitle?: string;
  items: ContextMenuItem[];
  onClose: () => void;
}

export function LiquidContextMenu({
  open,
  title,
  subtitle,
  items,
  onClose,
}: LiquidContextMenuProps) {
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    if (!open) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        onClose();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [open, onClose]);

  return (
    <AnimatePresence>
      {open && (
        <motion.div
          key="liquid-context-menu-backdrop"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={reduced ? REDUCED_FADE_TRANSITION : { duration: 0.18, ease: EASE_OUT_SOFT }}
          onClick={onClose}
          role="dialog"
          aria-modal="true"
          aria-label={title}
          className="fixed inset-0 z-50 flex items-center justify-center px-5 bg-[#08101E]/38 dark:bg-black/62 backdrop-blur-[4px]"
        >
          <motion.div
            key="liquid-context-menu-panel"
            initial={reduced ? { opacity: 0 } : { opacity: 0, scale: 0.9, y: 14 }}
            animate={{ opacity: 1, scale: 1, y: 0 }}
            exit={reduced ? { opacity: 0 } : { opacity: 0, scale: 0.94, y: 8 }}
            transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SOFT}
            onClick={(e) => e.stopPropagation()}
            className="w-full max-w-[340px] ui-glass-fab-menu rounded-[28px] p-2.5 space-y-1.5"
          >
            <div className="px-3 pt-2 pb-1.5 border-b border-[#1E3A8A]/10 dark:border-[#93C5FD]/16">
              <div className="type-card text-[#1E3A8A] dark:text-[#93C5FD] leading-tight">
                {title}
              </div>
              {subtitle && (
                <div className="type-label text-[#465363] dark:text-[#C8D9EF] mt-0.5">
                  {subtitle}
                </div>
              )}
            </div>

            <div className="space-y-1">
              {items.map((item) => {
                const Icon = item.Icon;
                const toneClasses =
                  item.tone === 'danger'
                    ? 'text-[#B83B1F] dark:text-[#FFA28B]'
                    : item.tone === 'primary'
                      ? 'text-[#1D4ED8] dark:text-[#93C5FD]'
                      : 'text-[#0B1526] dark:text-white';
                return (
                  <button
                    key={item.id}
                    type="button"
                    onClick={() => {
                      triggerAndroidHaptic('tap');
                      onClose();
                      item.onSelect();
                    }}
                    className={`press-spring w-full min-h-[52px] px-3 py-2.5 rounded-2xl flex items-center gap-3 text-left active:bg-[#1E3A8A]/12 dark:active:bg-[#93C5FD]/18 cursor-pointer ${toneClasses}`}
                  >
                    <span className="w-9 h-9 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                      <Icon className="w-[18px] h-[18px]" />
                    </span>
                    <span className="min-w-0 flex-1">
                      <span className="block font-display font-bold text-[0.9rem] leading-tight">
                        {item.label}
                      </span>
                      {item.subtitle && (
                        <span className="block type-label opacity-80 mt-0.5 truncate">
                          {item.subtitle}
                        </span>
                      )}
                    </span>
                    {item.tone === 'primary' && (
                      <Check className="w-4 h-4 shrink-0 opacity-75" />
                    )}
                  </button>
                );
              })}
            </div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}

/* ============================================================
   5. useLongPress — 500ms Android Long-Press Gesture Hook
   ============================================================ */
export function useLongPress<T>(
  onLongPress: (payload: T) => void,
  delayMs = 480
) {
  const timerRef = useRef<number | null>(null);
  const firedRef = useRef(false);
  const startPosRef = useRef<{ x: number; y: number } | null>(null);

  const clear = () => {
    if (timerRef.current) {
      window.clearTimeout(timerRef.current);
      timerRef.current = null;
    }
  };

  useEffect(() => clear, []);

  const bindLongPress = (payload: T) => ({
    onTouchStart: (e: ReactTouchEvent) => {
      if (e.touches.length !== 1) return;
      firedRef.current = false;
      startPosRef.current = {
        x: e.touches[0].clientX,
        y: e.touches[0].clientY,
      };
      clear();
      timerRef.current = window.setTimeout(() => {
        firedRef.current = true;
        triggerAndroidHaptic('longPress');
        onLongPress(payload);
      }, delayMs);
    },
    onTouchMove: (e: ReactTouchEvent) => {
      if (!startPosRef.current || e.touches.length !== 1) return;
      const dx = Math.abs(e.touches[0].clientX - startPosRef.current.x);
      const dy = Math.abs(e.touches[0].clientY - startPosRef.current.y);
      if (dx > 12 || dy > 12) {
        clear();
      }
    },
    onTouchEnd: () => {
      clear();
    },
    onTouchCancel: () => {
      clear();
    },
    onContextMenu: (e: React.MouseEvent) => {
      e.preventDefault();
      triggerAndroidHaptic('longPress');
      onLongPress(payload);
    },
  });

  const consumeLongPressFired = () => {
    if (firedRef.current) {
      firedRef.current = false;
      return true;
    }
    return false;
  };

  return { bindLongPress, consumeLongPressFired };
}
