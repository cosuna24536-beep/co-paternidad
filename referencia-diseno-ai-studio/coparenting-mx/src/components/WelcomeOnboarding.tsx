import { ArrowRight, Check } from 'lucide-react';
import {
  AnimatePresence,
  motion,
  useMotionValue,
  useTransform,
  type PanInfo,
} from 'motion/react';
import { useEffect, useState } from 'react';
import { BrandLogo } from './BrandLogo';
import {
  EASE_EMPHATIC,
  HapticButton,
  REDUCED_FADE_TRANSITION,
  SPRING_NAV,
  SPRING_SHEET,
  usePrefersReducedMotion,
} from './MotionPrimitives';

interface WelcomeOnboardingProps {
  open: boolean;
  onComplete: () => void;
}

interface OnboardingStep {
  id: string;
  badge: string;
  title: string;
  description: string;
  highlights: string[];
}

const STEPS: OnboardingStep[] = [
  {
    id: 'bienvenida',
    badge: 'Paso 1 de 3 · Bienvenida',
    title: 'Coparentalidad cálida y en orden',
    description:
      'CoParenting MX reúne lo importante de Sofía y Mateo en un mismo espacio tranquilo para coordinarte con Carlos sin estrés ni confusiones.',
    highlights: [
      'Resumen diario claro con agenda y filtro por hijo',
      'Salud, escuela, documentos y recuerdos siempre a la mano',
    ],
  },
  {
    id: 'custodia-gastos',
    badge: 'Paso 2 de 3 · Custodia y finanzas',
    title: 'Intercambios claros y gastos 50/50',
    description:
      'Consulta en el calendario con quién están los niños, prepara cada entrega con su checklist y registra gastos compartidos con liquidación transparente.',
    highlights: [
      'Próximo intercambio con hora, lugar y qué llevar',
      'Cálculo automático 50/50 y saldo listo para liquidar',
    ],
  },
  {
    id: 'ia-mensajes',
    badge: 'Paso 3 de 3 · Comunicación serena',
    title: 'Asistente IA y mensajes con calma',
    description:
      'Recibe ideas prácticas para organizar la semana y redacta mensajes respetuosos listos para compartir con Carlos en la pantalla de Mensajes.',
    highlights: [
      'Sugerencias paso a paso adaptadas a tu rutina',
      'Comunicación enfocada siempre en el bienestar de los niños',
    ],
  },
];

const STEP_VARIANTS = {
  enter: (dir: number) => ({ opacity: 0, x: dir * 34 }),
  center: { opacity: 1, x: 0 },
  exit: (dir: number) => ({ opacity: 0, x: dir * -28 }),
};

function StepArtwork({ stepIndex }: { stepIndex: number }) {
  if (stepIndex === 0) {
    return (
      <div className="flex items-center justify-center py-2">
        <BrandLogo
          variant="mark"
          size={136}
          alt="Logotipo de CoParenting MX"
          className="drop-shadow-[0_6px_16px_rgba(30,58,138,0.12)] dark:drop-shadow-[0_8px_20px_rgba(0,0,0,0.45)]"
        />
      </div>
    );
  }

  if (stepIndex === 1) {
    return (
      <svg viewBox="0 0 180 124" className="w-44 h-30 mx-auto" fill="none" aria-hidden="true">
        <path
          d="M145 24C165 44 162 84 138 104C114 124 62 125 36 104C10 83 14 40 40 20C66 0 125 4 145 24Z"
          className="fill-[#FEF5E3] dark:fill-[#332713]"
        />
        <rect
          x="36"
          y="28"
          width="68"
          height="68"
          rx="16"
          className="fill-white dark:fill-[#13223D] stroke-[#1E3A8A] dark:stroke-[#93C5FD]"
          strokeWidth="2.8"
        />
        <path
          d="M36 48H104"
          className="stroke-[#1E3A8A]/25 dark:stroke-[#93C5FD]/35"
          strokeWidth="2.5"
        />
        <circle cx="54" cy="64" r="5" className="fill-[#1E3A8A] dark:fill-[#93C5FD]" />
        <circle cx="70" cy="64" r="5" className="fill-[#1E3A8A] dark:fill-[#93C5FD]" />
        <circle cx="86" cy="64" r="5" className="fill-[#FF6B4A]" />
        <circle cx="54" cy="80" r="5" className="fill-[#FF6B4A]" />
        <circle cx="70" cy="80" r="5" className="fill-[#F59E0B]" />
        <rect
          x="90"
          y="54"
          width="58"
          height="46"
          rx="14"
          className="fill-[#1E3A8A] dark:fill-[#1D4ED8] stroke-[#FFF8F0] dark:stroke-[#0B1526]"
          strokeWidth="3"
        />
        <text
          x="119"
          y="82"
          textAnchor="middle"
          className="fill-white font-display font-bold text-[15px]"
        >
          50/50
        </text>
      </svg>
    );
  }

  return (
    <svg viewBox="0 0 180 124" className="w-44 h-30 mx-auto" fill="none" aria-hidden="true">
      <path
        d="M142 26C163 45 162 84 138 103C114 122 60 124 35 103C10 82 13 40 39 21C65 2 121 7 142 26Z"
        className="fill-[#FFF0EB] dark:fill-[#361E19]"
      />
      <rect
        x="34"
        y="26"
        width="82"
        height="48"
        rx="18"
        className="fill-white dark:fill-[#13223D] stroke-[#1E3A8A] dark:stroke-[#93C5FD]"
        strokeWidth="2.8"
      />
      <path
        d="M58 43L61 50L68 53L61 56L58 63L55 56L48 53L55 50L58 43Z"
        className="fill-[#F59E0B]"
      />
      <path
        d="M78 46H102M78 56H96"
        className="stroke-[#1E3A8A]/60 dark:stroke-[#93C5FD]/75"
        strokeWidth="3"
        strokeLinecap="round"
      />
      <rect
        x="66"
        y="62"
        width="82"
        height="44"
        rx="18"
        className="fill-[#1E3A8A] dark:fill-[#1D4ED8] stroke-[#FFF8F0] dark:stroke-[#0B1526]"
        strokeWidth="3"
      />
      <path
        d="M84 80H126M84 90H114"
        stroke="#FFFFFF"
        strokeOpacity="0.9"
        strokeWidth="3"
        strokeLinecap="round"
      />
      <circle cx="132" cy="88" r="5" className="fill-[#FF6B4A]" />
    </svg>
  );
}

export function WelcomeOnboarding({ open, onComplete }: WelcomeOnboardingProps) {
  const [step, setStep] = useState(0);
  const [direction, setDirection] = useState(1);
  const reduced = usePrefersReducedMotion();

  // Live horizontal drag value synced with the top progress bar
  const cardDragX = useMotionValue(0);
  const baseProgress = (step + 1) / STEPS.length;
  const liveDragDelta = useTransform(cardDragX, [-160, 0, 160], [1 / STEPS.length, 0, -1 / STEPS.length]);
  const liveProgressScale = useTransform(liveDragDelta, (delta) =>
    Math.max(1 / STEPS.length, Math.min(1, baseProgress + delta))
  );

  useEffect(() => {
    if (open) {
      setStep(0);
      setDirection(1);
      cardDragX.set(0);
    }
  }, [open, cardDragX]);

  useEffect(() => {
    cardDragX.set(0);
  }, [step, cardDragX]);

  useEffect(() => {
    if (!open) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        onComplete();
      } else if (e.key === 'ArrowRight') {
        setStep((prev) => {
          if (prev < STEPS.length - 1) {
            setDirection(1);
            return prev + 1;
          }
          return prev;
        });
      } else if (e.key === 'ArrowLeft') {
        setStep((prev) => {
          if (prev > 0) {
            setDirection(-1);
            return prev - 1;
          }
          return prev;
        });
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [open, onComplete]);

  const current = STEPS[step];
  const isLastStep = step === STEPS.length - 1;

  const handleNext = () => {
    if (isLastStep) {
      onComplete();
      return;
    }
    setDirection(1);
    setStep((prev) => Math.min(STEPS.length - 1, prev + 1));
  };

  const handleJumpStep = (targetIdx: number) => {
    if (targetIdx === step) return;
    setDirection(targetIdx > step ? 1 : -1);
    setStep(targetIdx);
  };

  const handleCardDragEnd = (_: MouseEvent | TouchEvent | PointerEvent, info: PanInfo) => {
    const swipedLeft = info.offset.x < -64 || info.velocity.x < -360;
    const swipedRight = info.offset.x > 64 || info.velocity.x > 360;

    if (swipedLeft && step < STEPS.length - 1) {
      setDirection(1);
      setStep((prev) => prev + 1);
    } else if (swipedRight && step > 0) {
      setDirection(-1);
      setStep((prev) => prev - 1);
    }
  };

  return (
    <AnimatePresence>
      {open && (
        <motion.div
          key="welcome-backdrop"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          exit={{ opacity: 0 }}
          transition={reduced ? REDUCED_FADE_TRANSITION : { duration: 0.24 }}
          className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-[#08101E]/45 dark:bg-black/68 backdrop-blur-[3px]"
          role="dialog"
          aria-modal="true"
          aria-label="Introducción de bienvenida a CoParenting MX"
        >
          <motion.div
            key="welcome-card"
            initial={reduced ? { opacity: 0 } : { opacity: 0, y: 20, scale: 0.94 }}
            animate={{ opacity: 1, y: 0, scale: 1 }}
            exit={reduced ? { opacity: 0 } : { opacity: 0, y: 14, scale: 0.96 }}
            transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHEET}
            className="ui-glass-sheet w-full max-w-[390px] max-h-[90dvh] overflow-y-auto overflow-x-hidden rounded-2xl p-6 space-y-5"
          >
            {/* Brand + Live Progress Bar + Step Dots */}
            <div className="space-y-3">
              <div className="flex items-center justify-between gap-2">
                <BrandLogo
                  variant="lockup"
                  size={24}
                  textClassName="type-label font-display font-bold text-[#1E3A8A] dark:text-[#93C5FD]"
                />

                <div className="flex items-center gap-1" role="tablist" aria-label="Pasos de bienvenida">
                  {STEPS.map((item, idx) => {
                    const active = idx === step;
                    return (
                      <button
                        key={item.id}
                        type="button"
                        role="tab"
                        aria-selected={active}
                        aria-label={`Ir al paso ${idx + 1} de ${STEPS.length}`}
                        onClick={() => handleJumpStep(idx)}
                        className="press-spring min-w-[36px] min-h-[40px] flex items-center justify-center rounded-full cursor-pointer"
                      >
                        <span
                          className={`block h-2 rounded-full transition-all duration-200 ${
                            active
                              ? 'w-6 bg-[#1E3A8A] dark:bg-[#93C5FD]'
                              : idx < step
                                ? 'w-2 bg-[#1E3A8A]/60 dark:bg-[#93C5FD]/70'
                                : 'w-2 bg-[#1E3A8A]/20 dark:bg-[#93C5FD]/25'
                          }`}
                        />
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* Live progress bar synced smoothly with draggable cards */}
              <div
                role="progressbar"
                aria-label="Progreso de bienvenida"
                aria-valuenow={Math.round(baseProgress * 100)}
                aria-valuemin={0}
                aria-valuemax={100}
                className="w-full h-1.5 rounded-full bg-[#1E3A8A]/14 dark:bg-[#93C5FD]/18 overflow-hidden"
              >
                <motion.div
                  style={{
                    scaleX: reduced ? baseProgress : liveProgressScale,
                    transformOrigin: 'left center',
                  }}
                  animate={reduced ? { scaleX: baseProgress } : undefined}
                  transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_NAV}
                  className="h-full w-full rounded-full bg-[#1E3A8A] dark:bg-[#93C5FD]"
                />
              </div>
            </div>

            {/* Draggable / swipeable step card synced with progress */}
            <AnimatePresence mode="wait" initial={false} custom={direction}>
              <motion.div
                key={current.id}
                custom={direction}
                style={reduced ? undefined : { x: cardDragX }}
                variants={reduced ? undefined : STEP_VARIANTS}
                initial={reduced ? { opacity: 0 } : 'enter'}
                animate={reduced ? { opacity: 1 } : 'center'}
                exit={reduced ? { opacity: 0 } : 'exit'}
                transition={
                  reduced
                    ? REDUCED_FADE_TRANSITION
                    : {
                        x: SPRING_NAV,
                        opacity: { duration: 0.18, ease: EASE_EMPHATIC },
                      }
                }
                drag={reduced ? false : 'x'}
                dragConstraints={{ left: 0, right: 0 }}
                dragElastic={0.34}
                dragMomentum={false}
                onDragEnd={handleCardDragEnd}
                className="space-y-4 touch-pan-y cursor-grab active:cursor-grabbing select-none"
              >
                <div className={`pt-1 ${reduced ? '' : 'animate-gentle-float'}`}>
                  <StepArtwork stepIndex={step} />
                </div>

                <div className="text-center space-y-2">
                  <div className="inline-block px-3 py-1 rounded-full ui-surface-muted type-label text-[#1E3A8A] dark:text-[#93C5FD]">
                    {current.badge}
                  </div>
                  <h2 className="type-section text-[#1E3A8A] dark:text-[#F4F1EA]">
                    {current.title}
                  </h2>
                  <p className="type-body-sm text-[#374151] dark:text-[#D5DFEC]">
                    {current.description}
                  </p>
                </div>

                <ul className="ui-card space-y-2">
                  {current.highlights.map((line) => (
                    <li
                      key={line}
                      className="flex items-start gap-2 type-body-sm font-medium text-[#1F2933] dark:text-[#E6ECF5]"
                    >
                      <span className="mt-1 w-4 h-4 rounded-full bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
                        <Check className="w-3 h-3" strokeWidth={3} />
                      </span>
                      <span>{line}</span>
                    </li>
                  ))}
                </ul>
              </motion.div>
            </AnimatePresence>

            <p className="text-center type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
              Desliza la tarjeta o toca {isLastStep ? 'Empezar' : 'Siguiente'}
            </p>

            {/* Footer actions: Saltar + Siguiente / Empezar */}
            <div className="flex items-center gap-2 pt-1">
              <button
                type="button"
                onClick={onComplete}
                className="press-spring min-h-[48px] px-4 rounded-2xl ui-glass-btn-secondary type-body-sm font-semibold cursor-pointer"
              >
                Saltar
              </button>

              <HapticButton
                type="button"
                onClick={handleNext}
                className="flex-1 min-h-[48px] px-4 rounded-2xl font-display font-bold type-body ui-glass-btn-primary flex items-center justify-center gap-2 cursor-pointer"
              >
                <span>{isLastStep ? 'Empezar' : 'Siguiente'}</span>
                <ArrowRight className="w-4 h-4" />
              </HapticButton>
            </div>
          </motion.div>
        </motion.div>
      )}
    </AnimatePresence>
  );
}
