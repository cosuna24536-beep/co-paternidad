import { Check, SlidersHorizontal, X } from 'lucide-react';
import { LayoutGroup, motion } from 'motion/react';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import {
  DraggableBottomSheet,
  HapticButton,
  REDUCED_FADE_TRANSITION,
  SPRING_FAST,
  usePrefersReducedMotion,
} from './MotionPrimitives';

export type CommunicationTone = 'BIFF' | 'Directo' | 'Cordial' | 'Firme';

export interface ToneDefinition {
  id: CommunicationTone;
  label: CommunicationTone;
  summary: string;
  example: string;
  aiDirective: string;
}

/**
 * Exact 4 tones for BIFF tone selector bottom sheet (IA + Mensajes).
 */
export const COMMUNICATION_TONES: ToneDefinition[] = [
  {
    id: 'BIFF',
    label: 'BIFF',
    summary: 'Breve, Informativo, Firme y Amigable. Ideal para acuerdos tranquilos.',
    example:
      'Hola Carlos, te confirmo que mañana a las 6:00 p.m. entrego a Sofía y Mateo en Puerta Norte con mochilas listas. ¡Gracias!',
    aiDirective: 'en tono BIFF (breve, informativo, firme y amigable)',
  },
  {
    id: 'Directo',
    label: 'Directo',
    summary: 'Claro, concreto y sin rodeos, enfocado solo en datos y horarios.',
    example:
      'Hola Carlos. Mañana lunes 23 la entrega es a las 6:00 p.m. en Puerta Norte. Llevan mochilas y chamarra.',
    aiDirective: 'en tono Directo (claro, concreto y con datos puntuales)',
  },
  {
    id: 'Cordial',
    label: 'Cordial',
    summary: 'Cálido, agradecido y colaborativo para mantener buena sintonía.',
    example:
      'Hola Carlos, espero que tengas buena semana. Mañana a las 6:00 p.m. llevo a Sofía y Mateo a Puerta Norte con todo listo. ¡Gracias por coordinarnos!',
    aiDirective: 'en tono Cordial (cálido, agradecido y colaborativo)',
  },
  {
    id: 'Firme',
    label: 'Firme',
    summary: 'Límites claros con respeto y serenidad, sin entrar en discusiones.',
    example:
      'Hola Carlos, mantengamos el horario acordado de las 6:00 p.m. en Puerta Norte para dar estabilidad a Sofía y Mateo. Gracias por respetarlo.',
    aiDirective: 'en tono Firme (límites claros con serenidad y respeto)',
  },
];

export function getToneDefinition(tone: CommunicationTone): ToneDefinition {
  return COMMUNICATION_TONES.find((t) => t.id === tone) ?? COMMUNICATION_TONES[0];
}

export function adaptDraftToTone(baseText: string, tone: CommunicationTone): string {
  const clean = baseText.trim();
  if (!clean) return getToneDefinition(tone).example;

  switch (tone) {
    case 'BIFF':
      return clean.endsWith('.') || clean.endsWith('!') || clean.endsWith('?')
        ? `${clean} Gracias por confirmarme.`
        : `${clean}. Gracias por confirmarme.`;
    case 'Directo':
      return clean
        .replace(/^hola carlos,?\s*/i, '')
        .replace(/por favor,?\s*/gi, '')
        .replace(/¡?gracias!?$/i, '')
        .trim()
        .replace(/^(.)/, (m) => `Carlos: ${m.toUpperCase()}`);
    case 'Cordial':
      return /^hola/i.test(clean)
        ? `${clean} ¡Muchas gracias por tu apoyo!`
        : `Hola Carlos, con gusto te comparto: ${clean} ¡Gracias!`;
    case 'Firme':
      return `Hola Carlos, te pido mantener este acuerdo por el bien de los niños: ${clean}`;
  }
}

interface ToneSelectorSheetProps {
  open: boolean;
  selectedTone: CommunicationTone;
  onSelectTone: (tone: CommunicationTone) => void;
  onApplyExample?: (exampleText: string) => void;
  onClose: () => void;
  contextLabel?: string;
}

export function ToneSelectorSheet({
  open,
  selectedTone,
  onSelectTone,
  onApplyExample,
  onClose,
  contextLabel = 'Elige el tono para tu mensaje',
}: ToneSelectorSheetProps) {
  const reduced = usePrefersReducedMotion();
  const activeDef = getToneDefinition(selectedTone);

  return (
    <DraggableBottomSheet
      open={open}
      onClose={onClose}
      ariaLabel="Selector de tono BIFF"
    >
      <div className="space-y-4">
        <div className="flex items-center justify-between gap-2">
          <div className="flex items-center gap-2.5 min-w-0">
            <div className="w-10 h-10 rounded-xl bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
              <SlidersHorizontal className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
                Tono de comunicación
              </h2>
              <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF]">
                {contextLabel}
              </p>
            </div>
          </div>

          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar selector de tono"
            className="press-spring min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 cursor-pointer shrink-0"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Exact 4 animated tone chips: BIFF, Directo, Cordial, Firme */}
        <LayoutGroup id="biff-tone-selector-chips">
          <div
            role="radiogroup"
            aria-label="Tonos disponibles"
            className="grid grid-cols-2 gap-2"
          >
            {COMMUNICATION_TONES.map((tone) => {
              const active = tone.id === selectedTone;
              return (
                <motion.button
                  key={tone.id}
                  type="button"
                  role="radio"
                  aria-checked={active}
                  whileTap={reduced ? undefined : { scale: 0.96 }}
                  transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_FAST}
                  onClick={() => onSelectTone(tone.id)}
                  className={`relative min-h-[52px] px-4 py-2.5 rounded-2xl border text-left flex items-center justify-between gap-2 cursor-pointer transition-colors ${
                    active
                      ? 'border-transparent text-white'
                      : 'ui-glass-btn-secondary'
                  }`}
                >
                  {active && (
                    <motion.span
                      layoutId={reduced ? undefined : 'biff-tone-active-pill'}
                      transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_FAST}
                      aria-hidden="true"
                      className="absolute inset-0 rounded-[15px] ui-glass-btn-primary z-0"
                    />
                  )}
                  <span className="relative z-10 type-card font-bold">{tone.label}</span>
                  {active && (
                    <motion.span
                      initial={reduced ? { opacity: 0 } : { scale: 0.7, opacity: 0 }}
                      animate={{ scale: 1, opacity: 1 }}
                      transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_FAST}
                      className="relative z-10 w-5 h-5 rounded-full bg-white/20 flex items-center justify-center shrink-0"
                    >
                      <Check className="w-3.5 h-3.5 text-white" strokeWidth={3} />
                    </motion.span>
                  )}
                </motion.button>
              );
            })}
          </div>
        </LayoutGroup>

        {/* Active tone guide & example preview */}
        <motion.div
          key={activeDef.id}
          initial={reduced ? { opacity: 0 } : { opacity: 0, y: 6 }}
          animate={{ opacity: 1, y: 0 }}
          transition={reduced ? REDUCED_FADE_TRANSITION : { duration: 0.22 }}
          className="ui-card space-y-2.5"
        >
          <div className="flex items-center justify-between gap-2">
            <span className="type-section-label text-[#1E3A8A] dark:text-[#93C5FD]">
              Enfoque · {activeDef.label}
            </span>
          </div>
          <p className="type-body-sm text-[#374151] dark:text-[#D5DFEC]">{activeDef.summary}</p>
          <div className="ui-surface-muted p-3.5 type-body-sm text-[#1F2933] dark:text-[#F4F1EA] italic">
            “{activeDef.example}”
          </div>
        </motion.div>

        <div className="flex items-center gap-2 pt-1">
          {onApplyExample && (
            <button
              type="button"
              onClick={() => {
                onApplyExample(activeDef.example);
                onClose();
              }}
              className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} flex-1 type-body-sm`}
            >
              Usar ejemplo
            </button>
          )}
          <HapticButton
            type="button"
            onClick={onClose}
            className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} flex-1 type-body-sm`}
          >
            Aplicar tono {activeDef.label}
          </HapticButton>
        </div>
      </div>
    </DraggableBottomSheet>
  );
}
