import {
  ArrowUp,
  BellRing,
  Check,
  CheckCheck,
  Clock,
  HeartHandshake,
  Mic,
  MicOff,
  Paperclip,
  SlidersHorizontal,
} from 'lucide-react';
import { AnimatePresence, motion } from 'motion/react';
import { useEffect, useRef, useState } from 'react';
import {
  EASE_OUT_SOFT,
  HapticButton,
  REDUCED_FADE_TRANSITION,
  SPRING_HERO,
  SPRING_TACTILE,
  StaggerItem,
  TypingDots,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import {
  ToneSelectorSheet,
  adaptDraftToTone,
  type CommunicationTone,
} from '../components/ToneSelectorSheet';
import { SUGGESTED_CHAT_REPLIES } from '../data/mockData';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type { ChatMessage } from '../types';

interface MessagesScreenProps {
  messages: ChatMessage[];
  onSendMessage: (text: string) => void;
  isCarlosTyping?: boolean;
  draftFromAi?: string;
  onClearDraft?: () => void;
  onAttachmentHint?: () => void;
}

const GENTLE_REMINDER_TEXT =
  'Hola Carlos, solo retomo mi mensaje anterior cuando tengas un momento, sin prisa. ¡Gracias!';

export function MessagesScreen({
  messages,
  onSendMessage,
  isCarlosTyping = false,
  draftFromAi,
  onClearDraft,
  onAttachmentHint,
}: MessagesScreenProps) {
  const [input, setInput] = useState(draftFromAi ?? '');
  const [selectedTone, setSelectedTone] = useState<CommunicationTone>('BIFF');
  const [showToneSheet, setShowToneSheet] = useState(false);
  const [voicePreviewActive, setVoicePreviewActive] = useState(false);
  // Prototype Flow exception state: Mensaje sin respuesta (false by default; never invents new chat history)
  const [showUnansweredState, setShowUnansweredState] = useState(false);
  const [reminderSentNotice, setReminderSentNotice] = useState(false);
  const listEndRef = useRef<HTMLDivElement>(null);
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    if (draftFromAi) {
      setInput(draftFromAi);
      onClearDraft?.();
    }
  }, [draftFromAi, onClearDraft]);

  useEffect(() => {
    listEndRef.current?.scrollIntoView({ behavior: reduced ? 'auto' : 'smooth' });
  }, [messages.length, isCarlosTyping, reduced]);

  // Identify Mariana's most recent message (used both for natural live unanswered state and state preview)
  let lastMamaIdx = -1;
  for (let i = messages.length - 1; i >= 0; i -= 1) {
    if (messages[i].sender === 'mama') {
      lastMamaIdx = i;
      break;
    }
  }

  const lastMessage = messages[messages.length - 1];
  const isNaturallyWaitingReply =
    Boolean(lastMessage) && lastMessage.sender === 'mama' && !isCarlosTyping;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = input.trim();
    if (!trimmed) return;
    setShowUnansweredState(false);
    setReminderSentNotice(false);
    setVoicePreviewActive(false);
    onSendMessage(trimmed);
    setInput('');
  };

  const handleSendGentleReminder = () => {
    setShowUnansweredState(false);
    setReminderSentNotice(true);
    onSendMessage(GENTLE_REMINDER_TEXT);
  };

  const handleSelectTone = (tone: CommunicationTone) => {
    setSelectedTone(tone);
    if (input.trim()) {
      setInput((prev) => adaptDraftToTone(prev, tone));
    }
  };

  return (
    <div className="flex flex-col min-h-dvh pb-[230px]">
      <ScreenHeader
        title="Mensajes con Carlos"
        subtitle="Comunicación respetuosa sobre Sofía y Mateo"
        scrollLinked
      />

      {/* Gentle context bar + subtle system state switcher for "Sin respuesta" */}
      <StaggerItem index={0} tier="subtle" className="px-4 pt-4 space-y-2">
        <div className="ui-surface-muted p-4 space-y-2.5">
          <div className="type-body-sm text-[#374151] dark:text-[#D5DFEC] flex items-start gap-2.5">
            <HeartHandshake className="w-4 h-4 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0 mt-0.5" />
            <span>Conversación local de ejemplo · Todo enfocado en el bienestar de los niños</span>
          </div>

          <div className="flex items-center justify-between gap-2 flex-wrap pt-2 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14">
            <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
              Estado de seguimiento:
            </span>
            <button
              type="button"
              onClick={() => {
                setShowUnansweredState((prev) => !prev);
                setReminderSentNotice(false);
              }}
              aria-pressed={showUnansweredState}
              className={`${UI_CONTROL_CLASSES.buttonSm} type-label border ${
                showUnansweredState
                  ? 'ui-surface-amber'
                  : 'ui-glass-btn-secondary'
              }`}
            >
              <Clock className="w-3.5 h-3.5 shrink-0" />
              <span>
                {showUnansweredState ? 'Ocultar estado: Sin respuesta' : 'Ver estado: Sin respuesta'}
              </span>
            </button>
          </div>
        </div>
      </StaggerItem>

      {/* Messages feed with date separators, directional spring entrances, and sent/read/unanswered states */}
      <div className="flex-1 px-4 pt-4 pb-8 space-y-4">
        {messages.map((msg, idx) => {
          const isMama = msg.sender === 'mama';
          const currentGroup = msg.dateGroup ?? 'Hoy · Dom 22 nov';
          const prevGroup =
            idx > 0 ? (messages[idx - 1].dateGroup ?? 'Hoy · Dom 22 nov') : null;
          const showDateSeparator = currentGroup !== prevGroup;
          const hasLaterPapaReply =
            isMama && messages.slice(idx + 1).some((later) => later.sender === 'papa');
          const isUnansweredTarget =
            isMama &&
            idx === lastMamaIdx &&
            (showUnansweredState || isNaturallyWaitingReply);
          const isRead = isMama && hasLaterPapaReply && !isUnansweredTarget;

          return (
            <div key={msg.id} className="space-y-3">
              {showDateSeparator && (
                <div
                  role="separator"
                  aria-label={`Mensajes de ${currentGroup}`}
                  className="flex items-center gap-3 py-1"
                >
                  <div className="flex-1 h-px bg-[#1E3A8A]/12 dark:bg-[#93C5FD]/16" />
                  <span className="px-3 py-1 rounded-full ui-surface-muted type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                    {currentGroup}
                  </span>
                  <div className="flex-1 h-px bg-[#1E3A8A]/12 dark:bg-[#93C5FD]/16" />
                </div>
              )}

              <motion.div
                initial={
                  reduced
                    ? { opacity: 0 }
                    : { opacity: 0, x: isMama ? 16 : -16, y: 8, scale: 0.97 }
                }
                animate={{ opacity: 1, x: 0, y: 0, scale: 1 }}
                transition={
                  reduced
                    ? REDUCED_FADE_TRANSITION
                    : {
                        ...SPRING_HERO,
                        delay: Math.min(idx * 0.045, 0.2),
                        opacity: { duration: 0.22, delay: Math.min(idx * 0.045, 0.2) },
                      }
                }
                className={`flex flex-col ${isMama ? 'items-end' : 'items-start'}`}
              >
                <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] mb-1 px-1">
                  {isMama ? 'Mariana (Tú)' : 'Carlos (Papá)'} · {msg.time}
                </span>
                <div
                  className={`max-w-[84%] rounded-2xl p-4 type-body ${
                    isMama
                      ? 'ui-glass-btn-primary rounded-br-sm'
                      : 'ui-card text-[#1F2933] dark:text-[#F4F1EA] rounded-bl-sm'
                  }`}
                >
                  <p>{msg.text}</p>
                  {isMama && (
                    <motion.div
                      key={`${msg.id}-${isUnansweredTarget ? 'unanswered' : isRead ? 'read' : 'sent'}`}
                      initial={reduced ? { opacity: 0 } : { opacity: 0.6, scale: 0.88 }}
                      animate={{ opacity: 1, scale: 1 }}
                      transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_TACTILE}
                      className={`mt-2 flex items-center justify-end gap-1 type-label ${
                        isUnansweredTarget ? 'text-[#FDE68A]' : 'text-white/85'
                      }`}
                    >
                      {isUnansweredTarget ? (
                        <>
                          <Clock className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
                          <span>Sin respuesta</span>
                        </>
                      ) : isRead ? (
                        <>
                          <CheckCheck className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
                          <span>Leído</span>
                        </>
                      ) : (
                        <>
                          <Check className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
                          <span>Enviado</span>
                        </>
                      )}
                    </motion.div>
                  )}
                </div>

                {/* Gentle follow-up action directly tied to the unanswered message state */}
                {isUnansweredTarget && (
                  <motion.div
                    initial={reduced ? { opacity: 0 } : { opacity: 0, y: 6 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={
                      reduced
                        ? REDUCED_FADE_TRANSITION
                        : { duration: 0.22, ease: EASE_OUT_SOFT }
                    }
                    role="status"
                    className="mt-2 max-w-[92%] rounded-2xl p-3.5 ui-surface-amber space-y-2.5"
                  >
                    <div className="flex items-start gap-2 type-body-sm">
                      <BellRing className="w-4 h-4 shrink-0 mt-0.5" />
                      <span>
                        <strong>Sin respuesta por ahora.</strong> Si necesitas confirmar, puedes
                        enviar un recordatorio tranquilo.
                      </span>
                    </div>
                    <div className="flex items-center gap-2 flex-wrap">
                      <HapticButton
                        type="button"
                        onClick={handleSendGentleReminder}
                        className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} flex-1 type-body-sm`}
                      >
                        Enviar recordatorio suave
                      </HapticButton>
                      <button
                        type="button"
                        onClick={() => setInput(GENTLE_REMINDER_TEXT)}
                        className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} flex-1 type-body-sm`}
                      >
                        Editar texto
                      </button>
                    </div>
                  </motion.div>
                )}
              </motion.div>
            </div>
          );
        })}

        {reminderSentNotice && !isCarlosTyping && (
          <div
            role="status"
            className="ui-surface-muted px-4 py-2.5 type-label text-[#1E3A8A] dark:text-[#A5CEFE] text-center"
          >
            Recordatorio suave enviado con tono sereno ✓
          </div>
        )}

        <AnimatePresence>
          {isCarlosTyping && (
            <motion.div
              key="carlos-typing"
              initial={reduced ? { opacity: 0 } : { opacity: 0, x: -12, y: 6 }}
              animate={{ opacity: 1, x: 0, y: 0 }}
              exit={{ opacity: 0 }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : { duration: 0.2, ease: EASE_OUT_SOFT }
              }
              className="flex flex-col items-start"
            >
              <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] mb-1 px-1">
                Carlos (Papá)
              </span>
              <div className="ui-card rounded-bl-sm">
                <TypingDots label="Escribiendo..." />
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        <div ref={listEndRef} />
      </div>

      {/* Suggested Replies + BIFF Tone Trigger + Frosted Glass Pill Composer */}
      <div className="sticky bottom-[108px] ui-glass-header !border-b-0 border-t px-4 py-3.5 space-y-2.5 transition-colors">
        <div
          data-no-swipe="true"
          className="flex flex-wrap gap-2 w-full"
        >
          {SUGGESTED_CHAT_REPLIES.map((reply, idx) => (
            <motion.button
              key={reply}
              type="button"
              initial={reduced ? { opacity: 0 } : { opacity: 0, y: 8, scale: 0.96 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      ...SPRING_HERO,
                      delay: 0.05 + idx * 0.04,
                      opacity: { duration: 0.2, delay: 0.05 + idx * 0.04 },
                    }
              }
              onClick={() => {
                setShowUnansweredState(false);
                onSendMessage(reply);
              }}
              className={`${UI_CONTROL_CLASSES.chipMd} max-w-full ui-glass-btn-secondary type-body-sm font-medium text-left whitespace-normal break-words leading-snug`}
            >
              {reply}
            </motion.button>
          ))}
        </div>

        {/* BIFF Tone Selector Trigger Row */}
        <div className="flex items-center justify-between gap-2">
          <button
            type="button"
            onClick={() => setShowToneSheet(true)}
            aria-label={`Cambiar tono de mensaje, actual: ${selectedTone}`}
            className={`${UI_CONTROL_CLASSES.buttonSm} bg-[#EBF2FF] dark:bg-[#1D355C] border border-[#1E3A8A]/18 dark:border-[#93C5FD]/26 text-[#1E3A8A] dark:text-[#A5CEFE] type-label`}
          >
            <SlidersHorizontal className="w-3.5 h-3.5 shrink-0" />
            <span>Tono: {selectedTone}</span>
          </button>

          {voicePreviewActive && (
            <span
              role="status"
              aria-live="polite"
              className="type-label text-[#465363] dark:text-[#B8C9DF]"
            >
              Voz en vista previa · escribe abajo
            </span>
          )}
        </div>

        {/* Pill-shaped frosted glass composer with microphone and haptic send arrow */}
        <form
          onSubmit={handleSubmit}
          className="ui-input-md !rounded-full flex items-center gap-1.5 !p-1.5"
        >
          <button
            type="button"
            onClick={onAttachmentHint}
            aria-label="Adjuntar foto o documento"
            title="Adjuntar"
            className="press-spring w-10 h-10 rounded-full text-[#1E3A8A] dark:text-[#93C5FD] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 flex items-center justify-center shrink-0 cursor-pointer"
          >
            <Paperclip className="w-4 h-4" />
          </button>
          <input
            type="text"
            value={input}
            onChange={(e) => {
              setInput(e.target.value);
              if (voicePreviewActive) setVoicePreviewActive(false);
            }}
            placeholder={`Escribe a Carlos (${selectedTone})...`}
            aria-label="Escribir mensaje a Carlos"
            className="flex-1 min-w-0 h-10 px-2 bg-transparent type-body text-[#1F2933] dark:text-[#F4F1EA] placeholder:text-[#4E5B6B] dark:placeholder:text-[#9DB3CE] focus:outline-none"
          />
          <button
            type="button"
            onClick={() => setVoicePreviewActive((prev) => !prev)}
            aria-pressed={voicePreviewActive}
            aria-label={voicePreviewActive ? 'Desactivar vista previa de voz' : 'Micrófono (vista previa)'}
            title="Micrófono"
            className={`press-spring w-10 h-10 rounded-full flex items-center justify-center shrink-0 transition-colors cursor-pointer ${
              voicePreviewActive
                ? 'bg-[#EBF2FF]/85 dark:bg-[#1D355C]/85 text-[#1E3A8A] dark:text-[#93C5FD]'
                : 'text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10'
            }`}
          >
            {voicePreviewActive ? <MicOff className="w-4 h-4" /> : <Mic className="w-4 h-4" />}
          </button>
          <HapticButton
            type="submit"
            disabled={!input.trim()}
            aria-label="Enviar mensaje"
            className="w-10 h-10 rounded-full ui-glass-btn-primary disabled:opacity-40 flex items-center justify-center shrink-0 cursor-pointer"
          >
            <ArrowUp className="w-5 h-5" strokeWidth={2.6} />
          </HapticButton>
        </form>
      </div>

      <ToneSelectorSheet
        open={showToneSheet}
        selectedTone={selectedTone}
        onSelectTone={handleSelectTone}
        onApplyExample={(example) => setInput(example)}
        onClose={() => setShowToneSheet(false)}
        contextLabel="Ajusta el tono antes de escribirle a Carlos"
      />
    </div>
  );
}
