/**
 * CoParenting MX — Central UI Kit Foundations, Design & Motion Tokens
 * Single source of truth for palette, S/M/L component heights, padding, radii,
 * typographic scale references, motion durations/springs, reduced-motion token swap,
 * and interactive component states (rest / pressed / focus / disabled / loading / success).
 *
 * Mirrors CSS custom properties in src/index.css without duplicating design systems.
 */

export const MOTION_TOKENS = {
  durations: {
    micro: 0.12,
    microMs: 120,
    screen: 0.32,
    screenMs: 320,
    shared: 0.36,
    sharedMs: 360,
    reducedFade: 0.1,
    reducedFadeMs: 100,
  },
  easings: {
    easeOutSoft: [0.16, 1, 0.3, 1] as const,
    easeEmphatic: [0.22, 1, 0.36, 1] as const,
    reducedFade: 'easeOut' as const,
  },
  /**
   * 2-keyframe spring presets ONLY (origin -> destination).
   * Never pass 3+ element keyframe arrays with type: 'spring'.
   */
  springs: {
    soft: {
      type: 'spring' as const,
      stiffness: 320,
      damping: 28,
      mass: 0.9,
    },
    fast: {
      type: 'spring' as const,
      stiffness: 520,
      damping: 30,
      mass: 0.72,
    },
    nav: {
      type: 'spring' as const,
      stiffness: 430,
      damping: 32,
      mass: 0.82,
    },
    sheet: {
      type: 'spring' as const,
      stiffness: 370,
      damping: 34,
      mass: 0.85,
    },
    sharedLayout: {
      type: 'spring' as const,
      stiffness: 360,
      damping: 32,
      mass: 0.88,
    },
  },
  /**
   * Reduced-motion = token swap.
   * Replaces springs, staggers, and bounces with a calm 100ms fade.
   */
  reducedMotionToken: {
    duration: 0.1,
    ease: 'easeOut' as const,
  },
} as const;

export const DESIGN_TOKENS = {
  palette: {
    cream: '#FFF8F0',
    creamDeep: '#F5EAE0',
    surfaceMuted: '#F7F1E8',
    ocean: '#1E3A8A',
    oceanHover: '#172E6E',
    oceanSoft: '#EBF2FF',
    coral: '#FF6B4A',
    coralDeep: '#B83B1F',
    coralSoft: '#FFF0EB',
    amber: '#F59E0B',
    amberDeep: '#92400E',
    amberSoft: '#FEF7E7',
    inkPrimary: '#1F2933',
    inkSecondary: '#465363',
    inkMuted: '#4E5B6B',
    dark: {
      canvas: '#0B1526',
      shellOuter: '#070E1A',
      card: '#13223D',
      surfaceMuted: '#192C4D',
      oceanAccent: '#93C5FD',
      oceanButton: '#1D4ED8',
      coralAccent: '#FFA28B',
      amberAccent: '#FCD34D',
      inkPrimary: '#F4F1EA',
      inkSecondary: '#C8D6E8',
    },
  },
  heights: {
    S: {
      px: 36,
      minHeightClass: 'min-h-[36px]',
      paddingClass: 'px-3 py-1.5',
      radiusClass: 'rounded-xl',
      usage: 'Chips de estado, etiquetas compactas y selectores de vista secundaria',
    },
    M: {
      px: 48,
      minHeightClass: 'min-h-[48px]',
      paddingClass: 'px-4 py-2.5',
      radiusClass: 'rounded-2xl',
      usage: 'Estándar táctil WCAG/Fitts: botones principales/secundarios, inputs, selects y chips táctiles',
    },
    L: {
      px: 56,
      minHeightClass: 'min-h-[56px]',
      paddingClass: 'px-4 py-3.5',
      radiusClass: 'rounded-2xl',
      usage: 'Acciones destacadas, tarjetas de comprobante y filas táctiles amplias',
    },
  },
  typography: {
    display: 'type-display',
    section: 'type-section',
    card: 'type-card',
    body: 'type-body',
    bodySm: 'type-body-sm',
    label: 'type-label',
    sectionLabel: 'type-section-label',
  },
  motion: MOTION_TOKENS,
  states: {
    rest: 'transition-colors duration-150',
    pressed: 'press-spring',
    focus: 'focus-visible:outline-2 focus-visible:outline-[#FF6B4A] focus-visible:outline-offset-2',
    disabled: 'disabled:opacity-45 disabled:cursor-not-allowed',
    loading: 'opacity-75 cursor-wait pointer-events-none',
    success: 'bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#A5CEFE] border-[#1E3A8A]/25 dark:border-[#93C5FD]/30',
  },
} as const;

export const UI_CONTROL_CLASSES = {
  buttonSm: 'ui-btn-sm press-spring cursor-pointer disabled:opacity-45 disabled:cursor-not-allowed',
  buttonMd: 'ui-btn-md press-spring cursor-pointer disabled:opacity-45 disabled:cursor-not-allowed',
  buttonLg: 'ui-btn-lg press-spring cursor-pointer disabled:opacity-45 disabled:cursor-not-allowed',
  buttonPrimary: 'ui-glass-btn-primary font-display font-bold active:shadow-none',
  buttonSecondary: 'ui-glass-btn-secondary font-semibold active:shadow-none',
  buttonHero: 'ui-glass-btn-hero font-display font-bold active:shadow-none',
  buttonMuted:
    'ui-surface-muted hover:border-[#1E3A8A]/28 dark:hover:border-[#93C5FD]/34 text-[#1E3A8A] dark:text-[#93C5FD] font-semibold',
  inputMd: 'ui-input-md',
  selectMd: 'ui-input-md',
  chipSm: 'ui-chip-sm',
  chipMd: 'ui-chip-md press-spring cursor-pointer',
} as const;
