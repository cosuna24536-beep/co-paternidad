import { ArrowLeft } from 'lucide-react';
import { motion, useMotionValueEvent, useScroll, useSpring } from 'motion/react';
import { useState, type ReactNode } from 'react';
import {
  EASE_EMPHATIC,
  REDUCED_FADE_TRANSITION,
  usePrefersReducedMotion,
} from './MotionPrimitives';

interface ScreenHeaderProps {
  title: string;
  subtitle?: string;
  onBack?: () => void;
  rightSlot?: ReactNode;
  /**
   * Enables scroll-linked gentle header compaction and a thin deep-blue
   * scroll progress bar (used in Gastos, Calendario, Reportes, Mensajes).
   */
  scrollLinked?: boolean;
  /**
   * Controls whether the built-in header scroll progress bar is shown when scrollLinked is true.
   * Defaults to true.
   */
  showProgressBar?: boolean;
}

export function ScreenHeader({
  title,
  subtitle,
  onBack,
  rightSlot,
  scrollLinked = false,
  showProgressBar = true,
}: ScreenHeaderProps) {
  const reduced = usePrefersReducedMotion();
  const [isCompact, setIsCompact] = useState(false);
  const { scrollY, scrollYProgress } = useScroll();
  const smoothProgress = useSpring(scrollYProgress, {
    stiffness: 280,
    damping: 32,
    mass: 0.35,
  });

  useMotionValueEvent(scrollY, 'change', (latest) => {
    if (!scrollLinked) return;
    const nextCompact = latest > 24;
    setIsCompact((prev) => (prev === nextCompact ? prev : nextCompact));
  });

  const compactActive = scrollLinked && isCompact && !reduced;

  return (
    <header
      className={`sticky top-0 z-20 ui-glass-header px-4 flex items-center justify-between gap-2 transition-[padding,box-shadow,background-color] duration-200 ${
        compactActive
          ? 'py-2.5 shadow-[0_8px_22px_rgba(30,58,138,0.10)] dark:shadow-[0_8px_24px_rgba(0,0,0,0.42)]'
          : 'py-4'
      }`}
    >
      <div className="flex items-center gap-2 min-w-0">
        {onBack && (
          <button
            type="button"
            onClick={onBack}
            aria-label="Volver a Inicio"
            className="min-w-[48px] min-h-[48px] -ml-2 rounded-full flex items-center justify-center text-[var(--theme-accent)] hover:bg-white/55 dark:hover:bg-white/10 press-spring cursor-pointer shrink-0 focus-visible:outline-2 focus-visible:outline-[var(--theme-accent)]"
          >
            <ArrowLeft className="w-5 h-5" />
          </button>
        )}
        <motion.div
          initial={reduced ? { opacity: 0 } : { opacity: 0, y: 6 }}
          animate={{ opacity: 1, y: 0 }}
          transition={
            reduced
              ? REDUCED_FADE_TRANSITION
              : { duration: 0.24, ease: EASE_EMPHATIC }
          }
          className="min-w-0"
        >
          <h1
            className={`text-[var(--theme-accent)] break-words transition-all duration-200 ${
              compactActive ? 'type-section' : 'type-display'
            }`}
          >
            {title}
          </h1>
          {subtitle && (
            <p
              className={`type-body-sm text-[var(--theme-text-muted)] transition-all duration-200 ${
                compactActive ? 'mt-0 text-[0.78rem]' : 'mt-1'
              }`}
            >
              {subtitle}
            </p>
          )}
        </motion.div>
      </div>
      {rightSlot && <div className="shrink-0">{rightSlot}</div>}

      {/* Thin deep-blue scroll progress bar tied directly to page scroll */}
      {scrollLinked && showProgressBar && (
        <motion.div
          aria-hidden="true"
          style={{
            scaleX: reduced ? scrollYProgress : smoothProgress,
            transformOrigin: 'left center',
          }}
          className="pointer-events-none absolute bottom-0 left-0 right-0 h-[2.5px] bg-[var(--theme-progress-bar)]"
        />
      )}
    </header>
  );
}
