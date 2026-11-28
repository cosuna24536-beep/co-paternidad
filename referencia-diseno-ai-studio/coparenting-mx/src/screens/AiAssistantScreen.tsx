import {
  ArrowUp,
  Check,
  CheckCheck,
  Compass,
  Info,
  MessageCircleHeart,
  Mic,
  MicOff,
  Paperclip,
  Scale,
  SlidersHorizontal,
  Sparkles,
  type LucideIcon,
} from 'lucide-react';
import { AnimatePresence, motion } from 'motion/react';
import { useEffect, useRef, useState } from 'react';
import {
  EASE_EMPHATIC,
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
  getToneDefinition,
  type CommunicationTone,
} from '../components/ToneSelectorSheet';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type { AiChatMessage } from '../types';

interface AiAssistantScreenProps {
  messages: AiChatMessage[];
  suggestedPrompts: string[];
  onAskAi: (prompt: string) => void;
  isAiTyping?: boolean;
  streamingMessageId?: string | null;
  onUseDraftInMessages: (draft: string) => void;
  onAttachmentHint?: () => void;
}

type AiToolId = 'mediador' | 'reescribir' | 'sugerencias';

const AI_TOOL_CARDS: {
  id: AiToolId;
  title: string;
  description: string;
  prompt: string;
  Icon: LucideIcon;
}[] = [
  {
    id: 'mediador',
    title: 'Mediador',
    description: 'Acuerdos serenos sobre cambios de horario y gastos 50/50.',
    prompt: '¿Cómo acordar un cambio de horario sin fricciones?',
    Icon: Scale,
  },
  {
    id: 'reescribir',
    title: 'Reescribir mensaje',
    description: 'Borradores amables y claros listos para enviar a Carlos.',
    prompt: 'Redacta un mensaje amable sobre el intercambio',
    Icon: MessageCircleHeart,
  },
  {
    id: 'sugerencias',
    title: 'Sugerencias',
    description: 'Ideas prácticas para organizar la semana y las mochilas.',
    prompt: '¿Cómo organizo la semana?',
    Icon: Compass,
  },
];

export function AiAssistantScreen({
  messages,
  suggestedPrompts,
  onAskAi,
  isAiTyping = false,
  streamingMessageId = null,
  onUseDraftInMessages,
  onAttachmentHint,
}: AiAssistantScreenProps) {
  const [input, setInput] = useState('');
  const [activeTool, setActiveTool] = useState<AiToolId | null>(null);
  const [selectedTone, setSelectedTone] = useState<CommunicationTone>('BIFF');
  const [showToneSheet, setShowToneSheet] = useState(false);
  const [voicePreviewActive, setVoicePreviewActive] = useState(false);
  const endRef = useRef<HTMLDivElement>(null);
  const reduced = usePrefersReducedMotion();
  const isBusy = isAiTyping || Boolean(streamingMessageId);
  const lastMessageText = messages[messages.length - 1]?.text ?? '';

  useEffect(() => {
    endRef.current?.scrollIntoView({
      behavior: reduced || Boolean(streamingMessageId) ? 'auto' : 'smooth',
    });
  }, [messages.length, isAiTyping, streamingMessageId, lastMessageText, reduced]);

  const askWithSelectedTone = (rawPrompt: string) => {
    const clean = rawPrompt.trim();
    if (!clean) return;
    if (selectedTone !== 'BIFF' && !clean.toLowerCase().includes('tono ')) {
      const toneDef = getToneDefinition(selectedTone);
      onAskAi(`${clean} (${toneDef.aiDirective})`);
      return;
    }
    onAskAi(clean);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = input.trim();
    if (!trimmed || isBusy) return;
    setVoicePreviewActive(false);
    askWithSelectedTone(trimmed);
    setInput('');
  };

  const handleToolClick = (tool: (typeof AI_TOOL_CARDS)[number]) => {
    setActiveTool(tool.id);
    setVoicePreviewActive(false);
    if (!isBusy) {
      askWithSelectedTone(tool.prompt);
    }
  };

  return (
    <div className="flex flex-col min-h-dvh pb-[230px]">
      <ScreenHeader
        title="Asistente IA"
        subtitle="Sugerencias prácticas de coparentalidad"
      />

      <StaggerItem index={0} tier="subtle" className="px-4 pt-4">
        <div className="ui-surface-amber rounded-2xl p-4 type-body-sm flex items-start gap-2.5">
          <Info className="w-4 h-4 shrink-0 mt-0.5" />
          <span>
            Guía práctica con respuestas locales de ejemplo para organización diaria y comunicación
            respetuosa. No sustituye orientación profesional.
          </span>
        </div>
      </StaggerItem>

      {/* AI Assistant pattern: 3 clear rounded capability cards */}
      <StaggerItem index={1} tier="hero" className="px-4 pt-4">
        <section aria-label="Herramientas del asistente IA" className="space-y-2">
          <h2 className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE] px-1">
            ¿Cómo te ayudo hoy?
          </h2>
          <div className="grid grid-cols-1 gap-2">
            {AI_TOOL_CARDS.map((tool) => {
              const ToolIcon = tool.Icon;
              const isSelected = activeTool === tool.id;
              return (
                <button
                  key={tool.id}
                  type="button"
                  disabled={isBusy}
                  aria-pressed={isSelected}
                  onClick={() => handleToolClick(tool)}
                  className={`ui-card-interactive w-full min-h-[64px] p-3.5 text-left flex items-center gap-3.5 transition-colors disabled:opacity-60 cursor-pointer ${
                    isSelected
                      ? '!border-[#1E3A8A] dark:!border-[#93C5FD] bg-[#F2F6FF] dark:bg-[#172A4A]'
                      : 'hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35'
                  }`}
                >
                  <div
                    className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                      isSelected
                        ? 'bg-[#1E3A8A] dark:bg-[#1D4ED8] text-white'
                        : 'ui-icon-neutral'
                    }`}
                  >
                    <ToolIcon className="w-5 h-5" aria-hidden="true" />
                  </div>
                  <div className="min-w-0">
                    <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                      {tool.title}
                    </div>
                    <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-0.5">
                      {tool.description}
                    </div>
                  </div>
                </button>
              );
            })}
          </div>
        </section>
      </StaggerItem>

      {/* Chat feed with date separators, directional spring entrances, and sent/seen states */}
      <div className="flex-1 px-4 pt-4 pb-8 space-y-4">
        {messages.map((msg, idx) => {
          const isUser = msg.role === 'user';
          const isStreamingThis = !isUser && msg.id === streamingMessageId;
          const currentGroup = msg.dateGroup ?? 'Hoy · Dom 22 nov';
          const prevGroup =
            idx > 0 ? (messages[idx - 1].dateGroup ?? 'Hoy · Dom 22 nov') : null;
          const showDateSeparator = currentGroup !== prevGroup;
          const isSeenByAi =
            isUser && messages.slice(idx + 1).some((later) => later.role === 'assistant');

          return (
            <div key={msg.id} className="space-y-3">
              {showDateSeparator && (
                <div
                  role="separator"
                  aria-label={`Conversación de ${currentGroup}`}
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
                    : { opacity: 0, x: isUser ? 16 : -16, y: 8, scale: 0.97 }
                }
                animate={{ opacity: 1, x: 0, y: 0, scale: 1 }}
                transition={
                  reduced
                    ? REDUCED_FADE_TRANSITION
                    : {
                        ...SPRING_HERO,
                        delay: Math.min(idx * 0.04, 0.14),
                        opacity: { duration: 0.22, delay: Math.min(idx * 0.04, 0.14) },
                      }
                }
                className={`flex flex-col ${isUser ? 'items-end' : 'items-start'}`}
              >
                {msg.time && (
                  <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] mb-1 px-1">
                    {isUser ? 'Mariana (Tú)' : 'Asistente IA'} · {msg.time}
                  </span>
                )}
                <div
                  aria-live={isStreamingThis ? 'polite' : undefined}
                  className={`max-w-[88%] rounded-2xl p-4 type-body whitespace-pre-line ${
                    isUser
                      ? 'ui-glass-btn-primary rounded-br-sm'
                      : 'ui-card text-[#1F2933] dark:text-[#F4F1EA] rounded-bl-sm'
                  }`}
                >
                  {!isUser && (
                    <div className="flex items-center gap-2 type-label text-[#1E3A8A] dark:text-[#93C5FD] mb-2">
                      <Sparkles className="w-4 h-4 shrink-0" />
                      <span>Asistente CoParenting MX</span>
                    </div>
                  )}

                  <span>{msg.text}</span>
                  {isStreamingThis && !reduced && (
                    <span
                      aria-hidden="true"
                      className="inline-block w-[2px] h-[1.05em] align-[-0.14em] ml-1 rounded-full bg-[#1E3A8A] dark:bg-[#93C5FD] animate-stream-cursor"
                    />
                  )}

                  {isUser && (
                    <motion.div
                      key={`${msg.id}-${isSeenByAi ? 'seen' : 'sent'}`}
                      initial={reduced ? { opacity: 0 } : { opacity: 0.6, scale: 0.88 }}
                      animate={{ opacity: 1, scale: 1 }}
                      transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_TACTILE}
                      className="mt-2 flex items-center justify-end gap-1 type-label text-white/85"
                    >
                      {isSeenByAi ? (
                        <>
                          <CheckCheck className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
                          <span>Visto</span>
                        </>
                      ) : (
                        <>
                          <Check className="w-3.5 h-3.5 shrink-0" aria-hidden="true" />
                          <span>Enviado</span>
                        </>
                      )}
                    </motion.div>
                  )}

                  {msg.suggestedDraft && !isStreamingThis && (
                    <motion.div
                      initial={reduced ? { opacity: 0 } : { opacity: 0, y: 6 }}
                      animate={{ opacity: 1, y: 0 }}
                      transition={
                        reduced
                          ? REDUCED_FADE_TRANSITION
                          : { duration: 0.24, ease: EASE_EMPHATIC }
                      }
                      className="mt-4 pt-4 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/14 space-y-2"
                    >
                      <div className="ui-surface-muted p-4 type-body-sm text-[#374151] dark:text-[#D5DFEC] italic">
                        “{msg.suggestedDraft}”
                      </div>
                      <button
                        type="button"
                        onClick={() => onUseDraftInMessages(msg.suggestedDraft!)}
                        className="press-spring w-full min-h-[48px] px-4 rounded-xl ui-glass-btn-secondary type-body-sm font-semibold flex items-center justify-center gap-2 cursor-pointer"
                      >
                        <MessageCircleHeart className="w-4 h-4 shrink-0" />
                        <span>Llevar a Mensajes con Carlos</span>
                      </button>
                    </motion.div>
                  )}
                </div>
              </motion.div>
            </div>
          );
        })}

        <AnimatePresence>
          {isAiTyping && (
            <motion.div
              key="ai-typing"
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
              <div className="ui-card rounded-bl-sm">
                <div className="flex items-center gap-2 type-label text-[#1E3A8A] dark:text-[#93C5FD] mb-2">
                  <Sparkles className="w-4 h-4 shrink-0" />
                  <span>Asistente CoParenting MX</span>
                </div>
                <TypingDots label="Escribiendo..." />
              </div>
            </motion.div>
          )}
        </AnimatePresence>

        <div ref={endRef} />
      </div>

      {/* Prompt chips + BIFF Tone Trigger + Frosted Glass Pill Composer */}
      <div className="sticky bottom-[108px] ui-glass-header !border-b-0 border-t px-4 py-3.5 space-y-2.5 transition-colors">
        <div className="flex flex-wrap gap-2 w-full">
          {suggestedPrompts.map((prompt, idx) => (
            <motion.button
              key={prompt}
              type="button"
              disabled={isBusy}
              initial={reduced ? { opacity: 0 } : { opacity: 0, y: 8, scale: 0.96 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              transition={
                reduced
                  ? REDUCED_FADE_TRANSITION
                  : {
                      ...SPRING_HERO,
                      delay: idx * 0.04,
                      opacity: { duration: 0.2, delay: idx * 0.04 },
                    }
              }
              onClick={() => askWithSelectedTone(prompt)}
              className="press-spring max-w-full min-h-[48px] px-3.5 py-2 rounded-xl ui-glass-btn-secondary type-body-sm font-medium text-left whitespace-normal break-words leading-snug disabled:opacity-50 cursor-pointer"
            >
              {prompt}
            </motion.button>
          ))}
        </div>

        {/* BIFF Tone selector trigger + honest voice preview caption */}
        <div className="flex items-center justify-between gap-2 flex-wrap">
          <button
            type="button"
            onClick={() => setShowToneSheet(true)}
            aria-label={`Cambiar tono del asistente, actual: ${selectedTone}`}
            className={`${UI_CONTROL_CLASSES.buttonSm} bg-[#EBF2FF] dark:bg-[#1D355C] border border-[#1E3A8A]/18 dark:border-[#93C5FD]/26 text-[#1E3A8A] dark:text-[#A5CEFE] type-label`}
          >
            <SlidersHorizontal className="w-3.5 h-3.5 shrink-0" />
            <span>Tono: {selectedTone}</span>
          </button>

          <span
            role="status"
            aria-live="polite"
            className="type-label text-[#465363] dark:text-[#B8C9DF]"
          >
            {voicePreviewActive
              ? 'Voz en vista previa · escribe o elige una tarjeta'
              : 'Micrófono o texto'}
          </span>
        </div>

        {/* Pill-shaped frosted glass composer with microphone and haptic send arrow */}
        <form
          onSubmit={handleSubmit}
          className="ui-input-md !rounded-full flex items-center gap-1.5 !p-1.5"
        >
          <button
            type="button"
            onClick={onAttachmentHint}
            aria-label="Adjuntar archivo de referencia"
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
            placeholder={`Pregunta al asistente (${selectedTone})...`}
            aria-label="Escribir consulta al asistente"
            className="flex-1 min-w-0 h-10 px-2 bg-transparent type-body text-[#1F2933] dark:text-[#F4F1EA] placeholder:text-[#4E5B6B] dark:placeholder:text-[#9DB3CE] focus:outline-none"
          />
          <button
            type="button"
            onClick={() => setVoicePreviewActive((prev) => !prev)}
            aria-pressed={voicePreviewActive}
            aria-label={
              voicePreviewActive
                ? 'Desactivar vista previa de micrófono'
                : 'Toca para hablar (vista previa de voz)'
            }
            title={voicePreviewActive ? 'Cerrar aviso de voz' : 'Toca para hablar'}
            className={`press-spring w-10 h-10 rounded-full flex items-center justify-center shrink-0 transition-colors cursor-pointer ${
              voicePreviewActive
                ? 'bg-[#EBF2FF]/85 dark:bg-[#1D355C]/85 text-[#1E3A8A] dark:text-[#93C5FD]'
                : 'text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10'
            }`}
          >
            {voicePreviewActive ? (
              <MicOff className="w-4 h-4" />
            ) : (
              <Mic className="w-4 h-4" />
            )}
          </button>
          <HapticButton
            type="submit"
            disabled={!input.trim() || isBusy}
            aria-label="Enviar consulta"
            className="w-10 h-10 rounded-full ui-glass-btn-primary disabled:opacity-40 flex items-center justify-center shrink-0 cursor-pointer"
          >
            <ArrowUp className="w-5 h-5" strokeWidth={2.6} />
          </HapticButton>
        </form>
      </div>

      <ToneSelectorSheet
        open={showToneSheet}
        selectedTone={selectedTone}
        onSelectTone={setSelectedTone}
        onApplyExample={(example) => setInput(`Reescribe este mensaje: ${example}`)}
        onClose={() => setShowToneSheet(false)}
        contextLabel="Define el tono para las respuestas del asistente"
      />
    </div>
  );
}
