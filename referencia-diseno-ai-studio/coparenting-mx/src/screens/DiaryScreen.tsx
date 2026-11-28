import { CloudSun, Coffee, Heart, HeartHandshake, Plus, Search, Sun, X, type LucideIcon } from 'lucide-react';
import { motion } from 'motion/react';
import { useEffect, useState } from 'react';
import { ChildAvatar } from '../components/ChildAvatar';
import { ChildFilterTabs } from '../components/ChildFilterTabs';
import {
  AnimatedCount,
  CelebrationSparkles,
  DraggableBottomSheet,
  EASE_EMPHATIC,
  EmptyStateCard,
  SPRING_TACTILE,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import { CHILDREN } from '../data/mockData';
import type { ChildFilter, ChildId, DiaryEntry } from '../types';

interface DiaryScreenProps {
  entries: DiaryEntry[];
  openAddTrigger?: number;
  onToggleLike: (id: string) => void;
  onAddEntry: (entry: { childId: ChildId; title: string; story: string; emoji: string }) => void;
  onBack: () => void;
}

const EMOJI_CHOICES = ['🌟', '📚', '🎨', '🚲', '⚽', '🎵', '💛'];

type DailyCheckInId = 'tranquila' | 'agradecida' | 'prisa' | 'cansada';

const CHECKIN_STORAGE_KEY = 'coparenting-mx-daily-checkin';

const DAILY_CHECKIN_OPTIONS: {
  id: DailyCheckInId;
  label: string;
  reminder: string;
  Icon: LucideIcon;
}[] = [
  {
    id: 'tranquila',
    label: 'Tranquila',
    reminder:
      'Qué bien cerrar el domingo con calma. Si hoy surge un momento bonito con Sofía o Mateo, guárdalo aquí sin prisas.',
    Icon: Sun,
  },
  {
    id: 'agradecida',
    label: 'Agradecida',
    reminder:
      'Anotar una frase corta de hoy ayuda a conservar estos días que pasan rápido. Un pequeño recuerdo basta.',
    Icon: HeartHandshake,
  },
  {
    id: 'prisa',
    label: 'Con prisa',
    reminder:
      'Un paso a la vez: hoy no hace falta escribir algo largo. Respira un momento; el diario te espera cuando gustes.',
    Icon: CloudSun,
  },
  {
    id: 'cansada',
    label: 'Cansada',
    reminder:
      'También se vale descansar y dejar las tareas pendientes para mañana. Estás haciendo un gran trabajo acompañando a tus hijos.',
    Icon: Coffee,
  },
];

function readSavedCheckIn(): DailyCheckInId | null {
  if (typeof window === 'undefined') return null;
  try {
    const saved = window.localStorage.getItem(CHECKIN_STORAGE_KEY);
    if (
      saved === 'tranquila' ||
      saved === 'agradecida' ||
      saved === 'prisa' ||
      saved === 'cansada'
    ) {
      return saved;
    }
    return null;
  } catch {
    return null;
  }
}

function normalizeSearch(value: string): string {
  return value
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .toLowerCase()
    .trim();
}

export function DiaryScreen({
  entries,
  openAddTrigger = 0,
  onToggleLike,
  onAddEntry,
  onBack,
}: DiaryScreenProps) {
  const [childFilter, setChildFilter] = useState<ChildFilter>('todos');
  const [searchQuery, setSearchQuery] = useState('');
  const [selectedMood, setSelectedMood] = useState<DailyCheckInId | null>(readSavedCheckIn);
  const [showAdd, setShowAdd] = useState(false);
  const [childId, setChildId] = useState<ChildId>('sofia');
  const [title, setTitle] = useState('');
  const [story, setStory] = useState('');
  const [emoji, setEmoji] = useState('🌟');
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    if (openAddTrigger > 0) {
      setShowAdd(true);
    }
  }, [openAddTrigger]);

  const handleSelectMood = (next: DailyCheckInId) => {
    setSelectedMood(next);
    try {
      window.localStorage.setItem(CHECKIN_STORAGE_KEY, next);
    } catch {
      // Ignore storage restrictions
    }
  };

  const activeMoodOption = DAILY_CHECKIN_OPTIONS.find((opt) => opt.id === selectedMood) ?? null;

  useEffect(() => {
    if (!showAdd) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        setShowAdd(false);
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [showAdd]);

  const normalizedQuery = normalizeSearch(searchQuery);

  const filtered = entries.filter((entry) => {
    const matchesChild = childFilter === 'todos' || entry.childId === childFilter;
    if (!matchesChild) return false;
    if (!normalizedQuery) return true;

    const childName = CHILDREN[entry.childId].name;
    const haystack = normalizeSearch(
      `${entry.title} ${entry.story} ${childName} ${entry.author}`
    );
    return haystack.includes(normalizedQuery);
  });

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    if (!title.trim() || !story.trim()) return;
    onAddEntry({ childId, title: title.trim(), story: story.trim(), emoji });
    setTitle('');
    setStory('');
    setEmoji('🌟');
    setShowAdd(false);
  };

  return (
    <div className="pb-[220px]">
      <ScreenHeader
        title="Diario de crecimiento"
        subtitle="Logros y recuerdos de Sofía y Mateo"
        onBack={onBack}
        rightSlot={
          <button
            type="button"
            onClick={() => setShowAdd(true)}
            className="press-spring min-h-[48px] px-4 rounded-2xl ui-glass-btn-primary font-display type-body-sm font-bold flex items-center gap-1.5 cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            <span>Recuerdo</span>
          </button>
        }
      />

      <div className="px-4 pt-4 space-y-6">
        {/* AI Mental Wellness pattern: Calm Daily Check-In */}
        <StaggerItem index={0} tier="hero">
          <section
            aria-label="Check-in diario"
            className="ui-card space-y-3"
          >
            <div className="space-y-1">
              <div className="type-section-label text-[#1E3A8A] dark:text-[#93C5FD]">
                Pausa diaria · Domingo 22 nov
              </div>
              <h2 className="type-section text-[#1F2933] dark:text-[#F4F1EA]">
                ¿Cómo te sientes hoy?
              </h2>
            </div>

            <div className="grid grid-cols-2 gap-2" role="group" aria-label="Estado de ánimo de hoy">
              {DAILY_CHECKIN_OPTIONS.map((option) => {
                const MoodIcon = option.Icon;
                const active = selectedMood === option.id;
                return (
                  <button
                    key={option.id}
                    type="button"
                    aria-pressed={active}
                    onClick={() => handleSelectMood(option.id)}
                    className={`press-spring min-h-[48px] px-3 py-2 rounded-xl border type-body-sm font-semibold flex items-center gap-2 text-left transition-colors cursor-pointer ${
                      active
                        ? 'ui-glass-btn-primary'
                        : 'ui-surface-muted text-[#1F2933] dark:text-[#E6ECF5] hover:border-[#1E3A8A]/28 dark:hover:border-[#93C5FD]/32'
                    }`}
                  >
                    <MoodIcon className="w-4 h-4 shrink-0" aria-hidden="true" />
                    <span>{option.label}</span>
                  </button>
                );
              })}
            </div>

            <p className="ui-surface-muted p-3.5 type-body-sm text-[#374151] dark:text-[#D5DFEC] leading-relaxed">
              {activeMoodOption
                ? activeMoodOption.reminder
                : 'Un minuto de calma también cuenta. Elige cómo llegas hoy para recibir un recordatorio suave.'}
            </p>
          </section>
        </StaggerItem>

        <div className="space-y-2">
          <StaggerItem index={1} tier="subtle">
            <ChildFilterTabs value={childFilter} onChange={setChildFilter} />
          </StaggerItem>

          {/* Live Search Field */}
          <StaggerItem index={2} tier="subtle">
            <div className="relative flex items-center">
              <Search
                aria-hidden="true"
                className="pointer-events-none absolute left-4 w-4 h-4 text-[#4E5B6B] dark:text-[#9DB3CE]"
              />
              <input
                type="search"
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                placeholder="Buscar recuerdos..."
                aria-label="Buscar recuerdos por título, texto o hijo"
                className="ui-input-md w-full h-12 !pl-11 !pr-12 type-body"
              />
              {searchQuery && (
                <button
                  type="button"
                  onClick={() => setSearchQuery('')}
                  aria-label="Limpiar búsqueda del diario"
                  className="press-spring absolute right-0 min-w-[48px] min-h-[48px] rounded-2xl flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:text-[#1E3A8A] dark:hover:text-[#93C5FD] cursor-pointer"
                >
                  <X className="w-4 h-4" />
                </button>
              )}
            </div>
          </StaggerItem>

          <StaggerItem index={3} tier="subtle">
            <div className="flex items-center justify-between px-1 type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums">
              <span>
                <AnimatedCount value={filtered.length} durationMs={360} />{' '}
                {filtered.length === 1 ? 'recuerdo en esta vista' : 'recuerdos en esta vista'}
              </span>
              {filtered.length !== entries.length && <span>de {entries.length}</span>}
            </div>
          </StaggerItem>
        </div>

        {/* Entries Feed */}
        <div className="space-y-4">
          {filtered.length === 0 ? (
            <StaggerItem index={1} tier="primary">
              <EmptyStateCard
                variant="diary"
                title={
                  normalizedQuery
                    ? `Sin recuerdos con «${searchQuery.trim()}»`
                    : 'Este espacio está listo para un nuevo recuerdo'
                }
                description={
                  normalizedQuery
                    ? 'No encontramos momentos con esas palabras. Puedes limpiar la búsqueda para volver a ver el diario completo con calma.'
                    : 'No hace falta escribir algo largo: una frase breve sobre Sofía o Mateo basta para atesorar el día.'
                }
                actionLabel={normalizedQuery ? 'Limpiar búsqueda' : 'Guardar un recuerdo'}
                onAction={() => {
                  if (normalizedQuery) {
                    setSearchQuery('');
                  } else {
                    setShowAdd(true);
                  }
                }}
              />
            </StaggerItem>
          ) : (
            filtered.map((entry, idx) => {
              const child = CHILDREN[entry.childId];
              return (
                <StaggerItem
                  key={entry.id}
                  index={idx}
                  stepSec={0.065}
                  tier={idx === 0 ? 'hero' : 'secondary'}
                  revealOnScroll={idx > 0}
                >
                  <article
                    className={`ui-card !p-0 relative overflow-hidden ${
                      entry.isCelebration
                        ? '!border-[#D97706]/35 dark:!border-[#FCD34D]/40'
                        : ''
                    }`}
                  >
                    {entry.isCelebration && <CelebrationSparkles />}

                    {entry.image ? (
                      <div className="relative h-48 w-full bg-[#FEF7E7] dark:bg-[#2A2112]">
                        <img
                          src={entry.image}
                          alt={entry.title}
                          referrerPolicy="no-referrer"
                          className="w-full h-full object-cover"
                        />
                        {entry.isCelebration && (
                          <div className="absolute top-4 left-4 bg-[#1E3A8A]/94 text-[#FDE68A] type-label px-3 py-1 rounded-full">
                            ✨ Celebración especial
                          </div>
                        )}
                      </div>
                    ) : (
                      <div className="h-24 ui-surface-muted rounded-none border-0 border-b flex items-center justify-center text-4xl">
                        {entry.emoji}
                      </div>
                    )}

                    <div className="p-4 space-y-4">
                      <div className="flex items-start justify-between gap-2">
                        <div className="flex items-center gap-2 min-w-0">
                          <ChildAvatar childId={entry.childId} size="sm" animateEntry />
                          <div className="min-w-0">
                            <div className="type-body-sm font-bold text-[#1E3A8A] dark:text-[#93C5FD]">
                              {child.name}
                            </div>
                            <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                              {entry.dateLabel} · Por {entry.author}
                            </div>
                          </div>
                        </div>

                        <button
                          type="button"
                          onClick={() => onToggleLike(entry.id)}
                          aria-label={`Celebrar recuerdo ${entry.title}`}
                          aria-pressed={entry.likedByMe}
                          className={`press-spring min-h-[48px] min-w-[48px] px-3 rounded-xl flex items-center justify-center gap-1.5 type-label transition-colors cursor-pointer shrink-0 hover:shadow-[0_3px_10px_rgba(30,58,138,0.08)] active:shadow-none ${
                            entry.likedByMe
                              ? 'bg-[#FFF0EB] dark:bg-[#361E19] text-[#9E2F16] dark:text-[#FFB09B]'
                              : 'ui-surface-muted text-[#465363] dark:text-[#C8D6E8] hover:text-[#9E2F16] dark:hover:text-[#FFB09B]'
                          }`}
                        >
                          <motion.span
                            key={`${entry.id}-${entry.likedByMe ? 'liked' : 'unliked'}`}
                            initial={reduced ? false : { scale: entry.likedByMe ? 0.62 : 0.92 }}
                            animate={{ scale: 1 }}
                            transition={
                              reduced
                                ? { duration: 0 }
                                : entry.likedByMe
                                  ? { type: 'spring', stiffness: 520, damping: 14, mass: 0.65 }
                                  : SPRING_TACTILE
                            }
                            className="inline-flex"
                          >
                            <Heart
                              className="w-4 h-4"
                              fill={entry.likedByMe ? 'currentColor' : 'none'}
                            />
                          </motion.span>
                          <AnimatedCount value={entry.likes} durationMs={320} />
                        </button>
                      </div>

                      <div className="space-y-2">
                        <h3 className="type-section text-[#1F2933] dark:text-[#F4F1EA]">
                          {entry.title}
                        </h3>
                        <p className="type-body text-[#374151] dark:text-[#D5DFEC]">
                          {entry.story}
                        </p>
                      </div>
                    </div>
                  </article>
                </StaggerItem>
              );
            })
          )}
        </div>
      </div>

      {/* Add Diary Entry Draggable Sheet */}
      <DraggableBottomSheet
        open={showAdd}
        onClose={() => setShowAdd(false)}
        ariaLabel="Nuevo recuerdo del diario"
      >
        <div className="space-y-4">
          <div className="flex items-center justify-between gap-2">
            <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
              Guardar nuevo recuerdo
            </h2>
            <button
              type="button"
              onClick={() => setShowAdd(false)}
              aria-label="Cerrar"
              className="press-spring min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 cursor-pointer"
            >
              <X className="w-5 h-5" />
            </button>
          </div>

          <form onSubmit={handleSubmit} className="space-y-4">
            <motion.div
              initial={reduced ? false : { opacity: 0, y: 8 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: reduced ? 0 : 0.22, delay: reduced ? 0 : 0.04, ease: EASE_EMPHATIC }}
              className="grid grid-cols-2 gap-2"
            >
              {(['sofia', 'mateo'] as ChildId[]).map((id) => (
                <button
                  key={id}
                  type="button"
                  onClick={() => setChildId(id)}
                  className={`press-spring min-h-[48px] rounded-xl type-body-sm font-semibold border transition-colors cursor-pointer ${
                    childId === id
                      ? 'ui-glass-btn-primary'
                      : 'ui-glass-btn-secondary'
                  }`}
                >
                  {CHILDREN[id].name}
                </button>
              ))}
            </motion.div>

            <motion.div
              initial={reduced ? false : { opacity: 0, y: 8 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: reduced ? 0 : 0.22, delay: reduced ? 0 : 0.09, ease: EASE_EMPHATIC }}
              className="flex items-center gap-2 overflow-x-auto no-scrollbar py-1"
            >
              {EMOJI_CHOICES.map((em) => (
                <button
                  key={em}
                  type="button"
                  onClick={() => setEmoji(em)}
                  aria-label={`Elegir estado ${em}`}
                  aria-pressed={emoji === em}
                  className={`press-spring w-12 h-12 rounded-xl text-lg flex items-center justify-center shrink-0 border transition-colors cursor-pointer ${
                    emoji === em
                      ? 'ui-surface-amber scale-105 shadow-[0_2px_8px_rgba(217,119,6,0.16)]'
                      : 'ui-glass-btn-secondary'
                  }`}
                >
                  {em}
                </button>
              ))}
            </motion.div>

            <motion.div
              initial={reduced ? false : { opacity: 0, y: 8 }}
              animate={{ opacity: 1, y: 0 }}
              transition={{ duration: reduced ? 0 : 0.24, delay: reduced ? 0 : 0.14, ease: EASE_EMPHATIC }}
              className="space-y-4"
            >
              <input
                type="text"
                value={title}
                onChange={(e) => setTitle(e.target.value)}
                placeholder="Título del momento"
                className="ui-input-md w-full h-12 px-4 type-body"
              />

              <textarea
                rows={3}
                value={story}
                onChange={(e) => setStory(e.target.value)}
                placeholder="Cuenta qué pasó..."
                className="ui-input-md w-full p-4 type-body resize-none"
              />

              <button
                type="submit"
                disabled={!title.trim() || !story.trim()}
                className="press-spring w-full h-12 rounded-2xl ui-glass-btn-primary disabled:opacity-45 font-display font-bold type-body cursor-pointer"
              >
                Guardar en el Diario
              </button>
            </motion.div>
          </form>
        </div>
      </DraggableBottomSheet>
    </div>
  );
}

