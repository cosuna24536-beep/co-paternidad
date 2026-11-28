import {
  AnimatePresence,
  motion,
  useDragControls,
  useMotionValue,
  useReducedMotion,
  useTransform,
  type PanInfo,
  type Variants,
} from 'motion/react';
import {
  forwardRef,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ButtonHTMLAttributes,
  type CSSProperties,
  type ReactNode,
  type RefObject,
} from 'react';
import { MOTION_TOKENS } from '../theme/designTokens';
import type { ScreenId } from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import { BrandLogo } from './BrandLogo';

export { MOTION_TOKENS };

export const EASE_OUT_SOFT = MOTION_TOKENS.easings.easeOutSoft;
export const EASE_EMPHATIC = MOTION_TOKENS.easings.easeEmphatic;
export const REDUCED_FADE_TRANSITION = MOTION_TOKENS.reducedMotionToken;

export const SPRING_SOFT = MOTION_TOKENS.springs.soft;
export const SPRING_FAST = MOTION_TOKENS.springs.fast;
export const SPRING_TACTILE = MOTION_TOKENS.springs.fast;
export const SPRING_HERO = MOTION_TOKENS.springs.soft;
export const SPRING_NAV = MOTION_TOKENS.springs.nav;
export const SPRING_SHEET = MOTION_TOKENS.springs.sheet;
export const SPRING_SHARED = MOTION_TOKENS.springs.sharedLayout;

/**
 * Safely wraps a DOM/state transition with the native View Transitions API
 * when supported by the browser and reduced-motion is not active.
 */
export function runWithViewTransition(update: () => void, reduced: boolean): void {
  if (
    reduced ||
    typeof document === 'undefined' ||
    typeof (document as Document & { startViewTransition?: (cb: () => void) => unknown })
      .startViewTransition !== 'function'
  ) {
    update();
    return;
  }
  try {
    (
      document as Document & { startViewTransition: (cb: () => void) => unknown }
    ).startViewTransition(() => {
      update();
    });
  } catch {
    update();
  }
}

/**
 * Synchronous + reactive prefers-reduced-motion hook.
 * Reads matchMedia immediately on first render so counters, charts,
 * and screen transitions immediately use the 100ms fade token swap.
 */
export function usePrefersReducedMotion(): boolean {
  const motionReduced = useReducedMotion();
  const [mediaReduced, setMediaReduced] = useState<boolean>(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return false;
    return window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  });

  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    const handleChange = () => setMediaReduced(mq.matches);
    handleChange();
    mq.addEventListener?.('change', handleChange);
    return () => mq.removeEventListener?.('change', handleChange);
  }, []);

  return Boolean(motionReduced || mediaReduced);
}

/**
 * Simulated haptic-coupled release feedback (120ms scale-down-and-back +
 * brief visual weight/brightness settle flash). Visual-only in preview.
 */
export function useHapticRelease(reduced: boolean) {
  const [settling, setSettling] = useState(false);
  const timerRef = useRef<number | null>(null);

  useEffect(() => {
    return () => {
      if (timerRef.current) window.clearTimeout(timerRef.current);
    };
  }, []);

  const triggerHapticSettle = () => {
    if (reduced) return;
    setSettling(true);
    if (timerRef.current) window.clearTimeout(timerRef.current);
    timerRef.current = window.setTimeout(() => {
      setSettling(false);
    }, MOTION_TOKENS.durations.microMs);
  };

  return { settling, triggerHapticSettle };
}

interface HapticButtonProps
  extends Omit<
    ButtonHTMLAttributes<HTMLButtonElement>,
    'onAnimationStart' | 'onDrag' | 'onDragEnd' | 'onDragStart'
  > {
  buttonRef?: RefObject<HTMLButtonElement | null>;
  settleTone?: 'forest' | 'coral' | 'surface';
}

/**
 * Button with haptic-coupled motion:
 * - 120ms scale-down-and-back on press/release (2-keyframe springFast)
 * - Brief 120ms weight/ring settle flash right as the spring settles
 * - Reduced-motion token swap: 100ms opacity-only feedback
 */
export function HapticButton({
  buttonRef,
  settleTone = 'forest',
  className = '',
  onClick,
  disabled,
  children,
  ...rest
}: HapticButtonProps) {
  const reduced = usePrefersReducedMotion();
  const { settling, triggerHapticSettle } = useHapticRelease(reduced);

  const settleHighlightClass =
    settling && !disabled
      ? settleTone === 'coral'
        ? 'ring-2 ring-[#FF6B4A]/45 brightness-[1.06]'
        : settleTone === 'surface'
          ? 'ring-2 ring-[#1E3A8A]/30 dark:ring-[#93C5FD]/40 brightness-[1.03]'
          : 'ring-2 ring-[#93C5FD]/55 brightness-[1.07]'
      : '';

  return (
    <motion.button
      ref={buttonRef}
      disabled={disabled}
      whileTap={
        disabled
          ? undefined
          : reduced
            ? { opacity: 0.86 }
            : { scale: 0.94 }
      }
      transition={
        reduced
          ? REDUCED_FADE_TRANSITION
          : {
              scale: SPRING_FAST,
              duration: MOTION_TOKENS.durations.micro,
            }
      }
      onClick={(e) => {
        if (!disabled) {
          triggerHapticSettle();
          triggerAndroidHaptic('tap');
        }
        onClick?.(e);
      }}
      className={`${className} transition-[filter,box-shadow,background-color,border-color,color] duration-120 ${settleHighlightClass}`}
      {...rest}
    >
      {children}
    </motion.button>
  );
}

interface AnimatedScreenProps {
  screenKey: ScreenId | string;
  direction?: number;
  layout?: boolean;
  children: ReactNode;
}

interface ScreenMotionProfile {
  enterXPercent: number;
  enterY: number;
  enterScale: number;
  enterSpring: typeof SPRING_NAV | typeof SPRING_SOFT | typeof SPRING_SHARED;
  exitXPercent: number;
  exitY: number;
  exitScale: number;
  exitDuration: number;
  exitEase: typeof EASE_EMPHATIC | typeof EASE_OUT_SOFT;
  isSecondaryPush?: boolean;
}

/**
 * Per-view motion choreography derived strictly from MOTION_TOKENS.
 * Every view uses a smooth horizontal slide exit while the next view enters
 * simultaneously under AnimatePresence mode="popLayout".
 */
export const SCREEN_TRANSITION_PROFILES: Record<ScreenId, ScreenMotionProfile> = {
  inicio: {
    enterXPercent: 18,
    enterY: 8,
    enterScale: 0.992,
    enterSpring: SPRING_SOFT,
    exitXPercent: 22,
    exitY: 0,
    exitScale: 0.988,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
  },
  calendario: {
    enterXPercent: 22,
    enterY: 0,
    enterScale: 0.99,
    enterSpring: SPRING_NAV,
    exitXPercent: 26,
    exitY: 0,
    exitScale: 0.986,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
  },
  gastos: {
    enterXPercent: 16,
    enterY: 8,
    enterScale: 0.992,
    enterSpring: SPRING_SHARED,
    exitXPercent: 24,
    exitY: 0,
    exitScale: 0.986,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
  },
  ia: {
    enterXPercent: 14,
    enterY: 12,
    enterScale: 0.988,
    enterSpring: SPRING_SOFT,
    exitXPercent: 20,
    exitY: -4,
    exitScale: 0.986,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_OUT_SOFT,
  },
  mensajes: {
    enterXPercent: 24,
    enterY: 0,
    enterScale: 0.99,
    enterSpring: SPRING_NAV,
    exitXPercent: 26,
    exitY: 0,
    exitScale: 0.986,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
  },
  salud: {
    enterXPercent: 26,
    enterY: 4,
    enterScale: 0.99,
    enterSpring: SPRING_NAV,
    exitXPercent: 28,
    exitY: 0,
    exitScale: 0.985,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
    isSecondaryPush: true,
  },
  escuela: {
    enterXPercent: 26,
    enterY: 4,
    enterScale: 0.99,
    enterSpring: SPRING_NAV,
    exitXPercent: 28,
    exitY: 0,
    exitScale: 0.985,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
    isSecondaryPush: true,
  },
  documentos: {
    enterXPercent: 26,
    enterY: 4,
    enterScale: 0.99,
    enterSpring: SPRING_NAV,
    exitXPercent: 28,
    exitY: 0,
    exitScale: 0.985,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
    isSecondaryPush: true,
  },
  tareas: {
    enterXPercent: 24,
    enterY: 6,
    enterScale: 0.99,
    enterSpring: SPRING_NAV,
    exitXPercent: 26,
    exitY: 0,
    exitScale: 0.985,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
    isSecondaryPush: true,
  },
  diario: {
    enterXPercent: 20,
    enterY: 10,
    enterScale: 0.988,
    enterSpring: SPRING_SOFT,
    exitXPercent: 24,
    exitY: 0,
    exitScale: 0.986,
    exitDuration: MOTION_TOKENS.durations.shared,
    exitEase: EASE_OUT_SOFT,
    isSecondaryPush: true,
  },
  reportes: {
    enterXPercent: 22,
    enterY: 10,
    enterScale: 0.99,
    enterSpring: SPRING_SHARED,
    exitXPercent: 26,
    exitY: 0,
    exitScale: 0.985,
    exitDuration: MOTION_TOKENS.durations.screen,
    exitEase: EASE_EMPHATIC,
    isSecondaryPush: true,
  },
};

function buildScreenVariants(screenKey: string): Variants {
  const profile =
    SCREEN_TRANSITION_PROFILES[screenKey as ScreenId] ?? SCREEN_TRANSITION_PROFILES.inicio;

  return {
    enter: (dir: number) => {
      if (dir === 0) {
        return {
          opacity: 0,
          x: profile.isSecondaryPush ? `${profile.enterXPercent}%` : 0,
          y: profile.enterY || 12,
          scale: profile.enterScale,
        };
      }
      return {
        opacity: 0,
        x: dir > 0 ? `${profile.enterXPercent}%` : `-${profile.enterXPercent}%`,
        y: profile.enterY,
        scale: profile.enterScale,
      };
    },
    center: {
      opacity: 1,
      x: 0,
      y: 0,
      scale: 1,
      transition: {
        x: profile.enterSpring,
        y: { duration: MOTION_TOKENS.durations.screen, ease: EASE_EMPHATIC },
        scale: { duration: MOTION_TOKENS.durations.screen, ease: EASE_OUT_SOFT },
        opacity: { duration: MOTION_TOKENS.durations.screen * 0.72, ease: EASE_OUT_SOFT },
        layout: SPRING_SHARED,
      },
    },
    exit: (dir: number) => {
      const slideSign = dir === 0 ? (profile.isSecondaryPush ? 1 : -1) : dir > 0 ? -1 : 1;
      return {
        opacity: 0,
        x: `${slideSign * profile.exitXPercent}%`,
        y: profile.exitY,
        scale: profile.exitScale,
        transition: {
          x: { duration: profile.exitDuration, ease: profile.exitEase },
          y: { duration: profile.exitDuration, ease: profile.exitEase },
          scale: { duration: profile.exitDuration, ease: EASE_OUT_SOFT },
          opacity: { duration: profile.exitDuration * 0.72, ease: EASE_OUT_SOFT },
        },
      };
    },
  };
}

export const AnimatedScreen = forwardRef<HTMLDivElement, AnimatedScreenProps>(
  function AnimatedScreen({ screenKey, direction = 0, layout = true, children }, ref) {
    const reduced = usePrefersReducedMotion();
    const variants = useMemo(() => buildScreenVariants(screenKey), [screenKey]);

    return (
      <motion.div
        ref={ref}
        key={screenKey}
        layout={!reduced && layout ? 'position' : false}
        custom={direction}
        variants={reduced ? undefined : variants}
        initial={reduced ? { opacity: 0 } : 'enter'}
        animate={reduced ? { opacity: 1 } : 'center'}
        exit={reduced ? { opacity: 0 } : 'exit'}
        transition={reduced ? REDUCED_FADE_TRANSITION : { layout: SPRING_SHARED }}
        className="w-full"
        style={{ willChange: reduced ? undefined : 'transform, opacity' }}
      >
        {children}
      </motion.div>
    );
  }
);

export type StaggerTier = 'hero' | 'primary' | 'secondary' | 'subtle';

interface StaggerItemProps {
  index?: number;
  stepSec?: number;
  tier?: StaggerTier;
  revealOnScroll?: boolean;
  className?: string;
  children: ReactNode;
}

export function StaggerItem({
  index = 0,
  stepSec,
  tier = 'secondary',
  revealOnScroll = false,
  className,
  children,
}: StaggerItemProps) {
  const reduced = usePrefersReducedMotion();

  // Reduced-motion = token swap to 100ms calm fade, no cascade/translation
  if (reduced) {
    return (
      <motion.div
        initial={{ opacity: 0 }}
        animate={{ opacity: 1 }}
        transition={REDUCED_FADE_TRANSITION}
        className={className}
      >
        {children}
      </motion.div>
    );
  }

  const scrollProps = revealOnScroll
    ? {
        whileInView: { opacity: 1, y: 0, scale: 1 },
        viewport: { once: true, amount: 0.12 as const },
      }
    : {
        animate: { opacity: 1, y: 0, scale: 1 },
      };

  if (tier === 'hero') {
    const heroDelay = Math.min(0.02 + index * (stepSec ?? 0.045), 0.14);
    return (
      <motion.div
        initial={{ opacity: 0, y: 18, scale: 0.975 }}
        {...scrollProps}
        transition={{
          ...SPRING_SOFT,
          delay: heroDelay,
          opacity: { duration: 0.26, delay: heroDelay, ease: EASE_EMPHATIC },
        }}
        className={className}
      >
        {children}
      </motion.div>
    );
  }

  if (tier === 'primary') {
    const primaryDelay = Math.min(0.06 + index * (stepSec ?? 0.055), 0.26);
    return (
      <motion.div
        initial={{ opacity: 0, y: 14, scale: 0.99 }}
        {...scrollProps}
        transition={{
          duration: MOTION_TOKENS.durations.screen,
          delay: primaryDelay,
          ease: EASE_EMPHATIC,
        }}
        className={className}
      >
        {children}
      </motion.div>
    );
  }

  if (tier === 'subtle') {
    const subtleDelay = Math.min(0.1 + index * (stepSec ?? 0.045), 0.3);
    return (
      <motion.div
        initial={{ opacity: 0, y: 7 }}
        {...scrollProps}
        transition={{
          duration: 0.24,
          delay: subtleDelay,
          ease: EASE_OUT_SOFT,
        }}
        className={className}
      >
        {children}
      </motion.div>
    );
  }

  const secondaryDelay = Math.min(0.08 + index * (stepSec ?? 0.06), 0.34);
  return (
    <motion.div
      initial={{ opacity: 0, y: 11 }}
      {...scrollProps}
      transition={{
        duration: MOTION_TOKENS.durations.screen,
        delay: secondaryDelay,
        ease: EASE_OUT_SOFT,
      }}
      className={className}
    >
      {children}
    </motion.div>
  );
}

interface AnimatedCountProps {
  value: number;
  decimals?: number;
  prefix?: string;
  suffix?: string;
  durationMs?: number;
  formatLocale?: boolean;
  className?: string;
}

export function AnimatedCount({
  value,
  decimals = 0,
  prefix = '',
  suffix = '',
  durationMs = 640,
  formatLocale = true,
  className = '',
}: AnimatedCountProps) {
  const reduced = usePrefersReducedMotion();
  const prevValueRef = useRef<number>(reduced ? value : 0);
  const [displayValue, setDisplayValue] = useState<number>(reduced ? value : 0);

  useEffect(() => {
    if (reduced) {
      prevValueRef.current = value;
      setDisplayValue(value);
      return;
    }

    const startVal = prevValueRef.current;
    const delta = value - startVal;
    if (Math.abs(delta) < 0.0001) {
      setDisplayValue(value);
      return;
    }

    let rafId = 0;
    const startTime = performance.now();

    const tick = (now: number) => {
      const elapsed = now - startTime;
      const progress = Math.min(elapsed / durationMs, 1);
      const eased = 1 - Math.pow(1 - progress, 3);
      const current = startVal + delta * eased;
      setDisplayValue(current);

      if (progress < 1) {
        rafId = requestAnimationFrame(tick);
      } else {
        prevValueRef.current = value;
        setDisplayValue(value);
      }
    };

    rafId = requestAnimationFrame(tick);
    return () => {
      cancelAnimationFrame(rafId);
      prevValueRef.current = value;
    };
  }, [value, durationMs, reduced]);

  const rendered = reduced ? value : displayValue;
  const formatted =
    decimals > 0
      ? rendered.toFixed(decimals)
      : formatLocale
        ? Math.round(rendered).toLocaleString('es-MX')
        : String(Math.round(rendered));

  return (
    <span className={`tabular-nums ${className}`}>
      {prefix}
      {formatted}
      {suffix}
    </span>
  );
}

interface CountUpMxnProps {
  value: number;
  prefix?: string;
  suffix?: string;
  durationMs?: number;
  className?: string;
}

export function CountUpMxn({
  value,
  prefix = '$',
  suffix = ' MXN',
  durationMs = 660,
  className = '',
}: CountUpMxnProps) {
  const target = Math.abs(Math.round(value));
  return (
    <AnimatedCount
      value={target}
      prefix={prefix}
      suffix={suffix}
      durationMs={durationMs}
      className={className}
    />
  );
}

interface AnimatedBarProps {
  fraction: number;
  delay?: number;
  colorClassName?: string;
  trackClassName?: string;
  heightClassName?: string;
  barStyle?: CSSProperties;
  ariaLabel?: string;
}

export function AnimatedBar({
  fraction,
  delay = 0.14,
  colorClassName = 'bg-[#1E3A8A] dark:bg-[#93C5FD]',
  trackClassName = 'bg-[#F0E7DB] dark:bg-[#192C4D]',
  heightClassName = 'h-2',
  barStyle,
  ariaLabel,
}: AnimatedBarProps) {
  const reduced = usePrefersReducedMotion();
  const clamped = Math.max(0, Math.min(1, fraction));

  return (
    <div
      role={ariaLabel ? 'progressbar' : undefined}
      aria-label={ariaLabel}
      aria-valuenow={ariaLabel ? Math.round(clamped * 100) : undefined}
      aria-valuemin={ariaLabel ? 0 : undefined}
      aria-valuemax={ariaLabel ? 100 : undefined}
      className={`w-full ${heightClassName} rounded-full ${trackClassName} overflow-hidden`}
    >
      <motion.div
        initial={reduced ? false : { scaleX: 0 }}
        animate={{ scaleX: clamped }}
        transition={
          reduced
            ? REDUCED_FADE_TRANSITION
            : {
                duration: 0.62,
                delay,
                ease: EASE_EMPHATIC,
              }
        }
        style={{ transformOrigin: 'left center', ...barStyle }}
        className={`h-full w-full rounded-full ${colorClassName}`}
      />
    </div>
  );
}

interface DraggableBottomSheetProps {
  open: boolean;
  onClose: () => void;
  ariaLabel: string;
  disableDismiss?: boolean;
  enableSnapPoints?: boolean;
  initialSnap?: 'medium' | 'full';
  sheetRef?: RefObject<HTMLDivElement | null>;
  className?: string;
  children: ReactNode;
}

/**
 * Android Gesture-linked & interruptible Bottom Sheet with physical Snap Points:
 * - Supports medium (~66dvh) and full (~92dvh) snap heights when enableSnapPoints is true
 * - Drag up from medium -> expands to full; drag down from full -> snaps to medium; drag down from medium -> dismisses
 * - Live dragY coupled backdrop fade + scale
 * - Reduced-motion token swap to 100ms fade
 */
export function DraggableBottomSheet({
  open,
  onClose,
  ariaLabel,
  disableDismiss = false,
  enableSnapPoints = false,
  initialSnap = 'medium',
  sheetRef,
  className = '',
  children,
}: DraggableBottomSheetProps) {
  const reduced = usePrefersReducedMotion();
  const dragControls = useDragControls();
  const dragY = useMotionValue(0);
  const backdropFade = useTransform(dragY, [0, 260], [1, 0.2]);
  const panelScale = useTransform(dragY, [0, 260], [1, 0.97]);
  const [snapState, setSnapState] = useState<'medium' | 'full'>(initialSnap);

  useEffect(() => {
    if (open) {
      dragY.set(0);
      setSnapState(initialSnap);
    }
  }, [open, dragY, initialSnap]);

  const handleDragEnd = (_: MouseEvent | TouchEvent | PointerEvent, info: PanInfo) => {
    if (disableDismiss) return;

    if (enableSnapPoints) {
      // Dragged upward -> expand to full height
      if (snapState === 'medium' && (info.offset.y < -52 || info.velocity.y < -360)) {
        triggerAndroidHaptic('tap');
        setSnapState('full');
        return;
      }
      // Dragged downward from full -> either dismiss on fast swipe or collapse to medium
      if (snapState === 'full') {
        if (info.offset.y > 190 || info.velocity.y > 760) {
          triggerAndroidHaptic('tap');
          onClose();
          return;
        }
        if (info.offset.y > 56 || info.velocity.y > 320) {
          triggerAndroidHaptic('tap');
          setSnapState('medium');
          return;
        }
        return;
      }
    }

    if (info.offset.y > 88 || info.velocity.y > 420) {
      triggerAndroidHaptic('tap');
      onClose();
    }
  };

  const maxHeightClass = enableSnapPoints
    ? snapState === 'full'
      ? 'max-h-[93dvh] h-[91dvh]'
      : 'max-h-[70dvh]'
    : 'max-h-[90dvh]';

  return (
    <AnimatePresence>
      {open && (
        <motion.div
          key="sheet-backdrop"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={
            reduced
              ? REDUCED_FADE_TRANSITION
              : { duration: 0.22, ease: EASE_OUT_SOFT }
          }
          className="fixed inset-0 z-50 flex items-end justify-center"
          onClick={() => {
            if (!disableDismiss) onClose();
          }}
          role="dialog"
          aria-modal="true"
          aria-label={ariaLabel}
        >
          {/* Gesture-coupled soft frosted scrim */}
          <motion.div
            aria-hidden="true"
            style={reduced ? undefined : { opacity: backdropFade }}
            className="absolute inset-0 bg-[#08101E]/46 dark:bg-black/66 backdrop-blur-[3px]"
          />

          <motion.div
            ref={sheetRef}
            tabIndex={sheetRef ? -1 : undefined}
            key="sheet-panel"
            layout={!reduced && enableSnapPoints}
            style={reduced ? undefined : { y: dragY, scale: panelScale }}
            initial={reduced ? { opacity: 0 } : { y: '100%', opacity: 0.85 }}
            animate={reduced ? { opacity: 1 } : { y: 0, opacity: 1 }}
            exit={reduced ? { opacity: 0 } : { y: '100%', opacity: 0.6 }}
            transition={
              reduced
                ? REDUCED_FADE_TRANSITION
                : { ...SPRING_SHEET, layout: SPRING_SHEET }
            }
            drag={reduced || disableDismiss ? false : 'y'}
            dragControls={dragControls}
            dragListener={false}
            dragConstraints={{ top: 0, bottom: 0 }}
            dragElastic={{ top: enableSnapPoints && snapState === 'medium' ? 0.35 : 0.05, bottom: 0.6 }}
            dragMomentum={false}
            onDragEnd={handleDragEnd}
            onClick={(e) => e.stopPropagation()}
            className={`relative z-10 w-full max-w-[430px] ${maxHeightClass} flex flex-col ui-glass-sheet rounded-t-[28px] overflow-hidden ${className}`}
          >
            {/* Dedicated drag handle strip + snap toggle for effortless 1-hand Android reach */}
            <div
              onPointerDown={(e) => {
                if (!reduced && !disableDismiss) {
                  dragControls.start(e);
                }
              }}
              className="pt-3 pb-2.5 px-4 flex flex-col items-center justify-center gap-1.5 touch-none cursor-grab active:cursor-grabbing shrink-0"
            >
              <div className="w-12 h-1.5 rounded-full bg-[#1E3A8A]/28 dark:bg-[#93C5FD]/36" />
              {enableSnapPoints && !disableDismiss && (
                <button
                  type="button"
                  onPointerDown={(e) => e.stopPropagation()}
                  onClick={() => {
                    triggerAndroidHaptic('tap');
                    setSnapState((prev) => (prev === 'medium' ? 'full' : 'medium'));
                  }}
                  className="px-2.5 py-0.5 rounded-full text-[0.7rem] font-semibold text-[#1E3A8A]/80 dark:text-[#93C5FD]/90 bg-[#1E3A8A]/8 dark:bg-[#93C5FD]/12 cursor-pointer"
                >
                  {snapState === 'full' ? 'Vista media ↓' : 'Pantalla completa ↑'}
                </button>
              )}
            </div>

            <div className="overflow-y-auto px-4 pb-8 flex-1">{children}</div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}

interface TypingDotsProps {
  label?: string;
}

export function TypingDots({ label }: TypingDotsProps) {
  const reduced = usePrefersReducedMotion();

  return (
    <div
      className="inline-flex items-center gap-2"
      role="status"
      aria-label={label ?? 'Escribiendo respuesta'}
    >
      <span className="inline-flex items-center gap-1 py-1">
        <span
          className={`w-1.5 h-1.5 rounded-full bg-[#1E3A8A] dark:bg-[#93C5FD] ${
            reduced ? '' : 'animate-typing-dot'
          }`}
          style={reduced ? undefined : { animationDelay: '0ms' }}
        />
        <span
          className={`w-1.5 h-1.5 rounded-full bg-[#1E3A8A]/75 dark:bg-[#93C5FD]/80 ${
            reduced ? '' : 'animate-typing-dot'
          }`}
          style={reduced ? undefined : { animationDelay: '150ms' }}
        />
        <span
          className={`w-1.5 h-1.5 rounded-full bg-[#1E3A8A]/50 dark:bg-[#93C5FD]/55 ${
            reduced ? '' : 'animate-typing-dot'
          }`}
          style={reduced ? undefined : { animationDelay: '300ms' }}
        />
      </span>
      {label && (
        <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">{label}</span>
      )}
    </div>
  );
}

interface AnimatedSuccessCheckProps {
  accentColor?: string;
  bgColor?: string;
}

/**
 * Stroke-drawing SVG check for formal confirmations (liquidación, gasto registrado).
 * Strictly 2-keyframe spring (no 3-element spring arrays).
 */
export function AnimatedSuccessCheck({
  accentColor,
  bgColor,
}: AnimatedSuccessCheckProps) {
  const reduced = usePrefersReducedMotion();

  return (
    <motion.div
      initial={reduced ? { opacity: 0 } : { scale: 0.8, opacity: 0 }}
      animate={{ scale: 1, opacity: 1 }}
      transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SOFT}
      className="w-20 h-20 rounded-full bg-[#EBF2FF] dark:bg-[#1F3861] text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center mx-auto shadow-sm"
      style={bgColor ? { backgroundColor: bgColor } : undefined}
      aria-hidden="true"
    >
      <svg viewBox="0 0 56 56" className="w-12 h-12" fill="none">
        <motion.circle
          cx="28"
          cy="28"
          r="23"
          stroke={accentColor ?? 'currentColor'}
          strokeWidth="3"
          strokeLinecap="round"
          initial={reduced ? { pathLength: 1, opacity: 0.35 } : { pathLength: 0, opacity: 0.25 }}
          animate={{ pathLength: 1, opacity: 0.35 }}
          transition={
            reduced
              ? REDUCED_FADE_TRANSITION
              : { duration: 0.36, ease: EASE_OUT_SOFT }
          }
        />
        <motion.path
          d="M17.5 29 L24.8 36.2 L39 21"
          stroke={accentColor ?? 'currentColor'}
          strokeWidth="4.2"
          strokeLinecap="round"
          strokeLinejoin="round"
          initial={reduced ? { pathLength: 1 } : { pathLength: 0 }}
          animate={{ pathLength: 1 }}
          transition={
            reduced
              ? REDUCED_FADE_TRANSITION
              : { duration: 0.38, delay: 0.14, ease: EASE_OUT_SOFT }
          }
        />
      </svg>
    </motion.div>
  );
}

interface AnimatedInlineCheckProps {
  size?: number;
  className?: string;
}

/**
 * Compact stroke-drawing SVG check for inline confirmations
 * (e.g. custody agreement confirmed, settlement badge).
 */
export function AnimatedInlineCheck({
  size = 18,
  className = '',
}: AnimatedInlineCheckProps) {
  const reduced = usePrefersReducedMotion();

  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      aria-hidden="true"
      className={`shrink-0 ${className}`}
    >
      <motion.circle
        cx="12"
        cy="12"
        r="9.5"
        stroke="currentColor"
        strokeWidth="2"
        initial={reduced ? { pathLength: 1, opacity: 0.45 } : { pathLength: 0, opacity: 0.3 }}
        animate={{ pathLength: 1, opacity: 0.45 }}
        transition={
          reduced
            ? REDUCED_FADE_TRANSITION
            : { duration: 0.28, ease: EASE_OUT_SOFT }
        }
      />
      <motion.path
        d="M7.8 12.4 L10.8 15.4 L16.5 9.2"
        stroke="currentColor"
        strokeWidth="2.4"
        strokeLinecap="round"
        strokeLinejoin="round"
        initial={reduced ? { pathLength: 1 } : { pathLength: 0 }}
        animate={{ pathLength: 1 }}
        transition={
          reduced
            ? REDUCED_FADE_TRANSITION
            : { duration: 0.32, delay: 0.08, ease: EASE_OUT_SOFT }
        }
      />
    </svg>
  );
}

interface EmptyStateCardProps {
  variant: 'settled' | 'expenses' | 'tasks' | 'documents' | 'diary';
  title: string;
  description: string;
  actionLabel?: string;
  onAction?: () => void;
  compact?: boolean;
}

/**
 * Calm reactive empty state:
 * Features the brand logo heart (two hands forming a heart around the child)
 * gently pulsing with a calm rhythm when reduced-motion is off, plus a clear CTA.
 */
export function EmptyStateCard({
  variant: _variant,
  title,
  description,
  actionLabel,
  onAction,
  compact = false,
}: EmptyStateCardProps) {
  const reduced = usePrefersReducedMotion();

  const beatingBrandHeart = (size: number) => (
    <div className="relative inline-flex items-center justify-center">
      {!reduced && (
        <motion.span
          aria-hidden="true"
          initial={{ scale: 0.94, opacity: 0.35 }}
          animate={{ scale: 1.12, opacity: 0.1 }}
          transition={{
            duration: 1.9,
            repeat: Infinity,
            repeatType: 'reverse',
            ease: 'easeInOut',
          }}
          className="absolute inset-0 rounded-full bg-[#EBF2FF] dark:bg-[#223E6B]"
        />
      )}
      <motion.div
        initial={reduced ? false : { scale: 1 }}
        animate={reduced ? undefined : { scale: 1.055 }}
        transition={
          reduced
            ? undefined
            : {
                duration: 1.9,
                repeat: Infinity,
                repeatType: 'reverse',
                ease: 'easeInOut',
              }
        }
        className="relative z-10 p-2 rounded-full bg-white/75 dark:bg-[#13223D]/75 backdrop-blur-md border border-[#1E3A8A]/14 dark:border-[#93C5FD]/22 shadow-sm"
      >
        <BrandLogo variant="mark" size={size} decorative />
      </motion.div>
    </div>
  );

  if (compact) {
    return (
      <div className="ui-surface-muted p-4 flex items-center gap-4">
        <div className="shrink-0 flex items-center justify-center">
          {beatingBrandHeart(38)}
        </div>
        <div className="min-w-0 flex-1">
          <div className="type-card text-[#1E3A8A] dark:text-[#93C5FD]">{title}</div>
          <p className="type-body-sm text-[#374151] dark:text-[#D5DFEC] mt-1">{description}</p>
        </div>
      </div>
    );
  }

  return (
    <motion.div
      initial={reduced ? { opacity: 0 } : { opacity: 0, y: 8 }}
      animate={{ opacity: 1, y: 0 }}
      transition={
        reduced
          ? REDUCED_FADE_TRANSITION
          : { duration: MOTION_TOKENS.durations.screen, ease: EASE_OUT_SOFT }
      }
      className="ui-card p-6 text-center space-y-4"
    >
      <div className="flex justify-center pt-1">{beatingBrandHeart(64)}</div>
      <div className="space-y-1">
        <p className="type-card text-[#1E3A8A] dark:text-[#93C5FD]">{title}</p>
        <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] max-w-[280px] mx-auto">
          {description}
        </p>
      </div>
      {actionLabel && onAction && (
        <div className="pt-1">
          <HapticButton
            type="button"
            onClick={onAction}
            className="min-h-[48px] px-6 rounded-2xl ui-glass-btn-primary type-body-sm font-semibold cursor-pointer"
          >
            {actionLabel}
          </HapticButton>
        </div>
      )}
    </motion.div>
  );
}

const CONFETTI_PIECES: {
  left: string;
  color: string;
  delay: string;
  driftX: string;
  spin: string;
  sizeClass: string;
}[] = [
  { left: '10%', color: '#FF6B4A', delay: '60ms', driftX: '-8px', spin: '150deg', sizeClass: 'w-2 h-2 rounded-xs' },
  { left: '24%', color: '#F59E0B', delay: '180ms', driftX: '10px', spin: '-170deg', sizeClass: 'w-1.5 h-2.5 rounded-full' },
  { left: '38%', color: '#1E3A8A', delay: '90ms', driftX: '-6px', spin: '210deg', sizeClass: 'w-2 h-1.5 rounded-xs' },
  { left: '54%', color: '#FF6B4A', delay: '240ms', driftX: '12px', spin: '165deg', sizeClass: 'w-2 h-2 rounded-full' },
  { left: '68%', color: '#F59E0B', delay: '130ms', driftX: '-10px', spin: '-190deg', sizeClass: 'w-2 h-1.5 rounded-xs' },
  { left: '82%', color: '#1E3A8A', delay: '290ms', driftX: '6px', spin: '140deg', sizeClass: 'w-1.5 h-2.5 rounded-xs' },
  { left: '91%', color: '#F59E0B', delay: '160ms', driftX: '-8px', spin: '-145deg', sizeClass: 'w-2 h-2 rounded-full' },
];

export function CelebrationSparkles() {
  const reduced = usePrefersReducedMotion();
  if (reduced) return null;

  return (
    <div
      aria-hidden="true"
      className="pointer-events-none absolute inset-0 overflow-hidden z-10"
    >
      <div className="absolute inset-y-0 w-24 bg-gradient-to-r from-transparent via-white/45 to-transparent opacity-0 animate-gleam-once" />

      {CONFETTI_PIECES.map((piece, i) => (
        <span
          key={i}
          className={`absolute top-1 opacity-0 animate-confetti-once ${piece.sizeClass}`}
          style={
            {
              left: piece.left,
              backgroundColor: piece.color,
              '--confetti-delay': piece.delay,
              '--drift-x': piece.driftX,
              '--spin-deg': piece.spin,
            } as CSSProperties
          }
        />
      ))}
    </div>
  );
}
