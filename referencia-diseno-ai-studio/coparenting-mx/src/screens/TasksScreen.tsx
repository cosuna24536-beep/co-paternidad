import {
  BookOpen,
  Calendar,
  Check,
  Clock,
  HeartPulse,
  Home,
  Plus,
  ShoppingBag,
  type LucideIcon,
} from 'lucide-react';
import { motion } from 'motion/react';
import { useEffect, useRef, useState } from 'react';
import { SwipeActionRow } from '../components/AndroidMobilePrimitives';
import {
  AnimatedBar,
  AnimatedCount,
  EASE_OUT_SOFT,
  EmptyStateCard,
  SPRING_TACTILE,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import { CHILDREN } from '../data/mockData';
import type { ChildFilter, TaskItem } from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';

interface TasksScreenProps {
  tasks: TaskItem[];
  focusInputTrigger?: number;
  onToggleTask: (id: string) => void;
  onPostponeTask?: (id: string) => void;
  onAddTask: (title: string, child: ChildFilter) => void;
  onBack: () => void;
}

function getTaskCategoryIcon(category: string): LucideIcon {
  const lower = category.toLowerCase();
  if (lower.includes('escuela') || lower.includes('tarea')) return BookOpen;
  if (lower.includes('salud') || lower.includes('méd')) return HeartPulse;
  if (lower.includes('compra') || lower.includes('ropa')) return ShoppingBag;
  if (lower.includes('intercambio') || lower.includes('agenda')) return Calendar;
  return Home;
}

export function TasksScreen({
  tasks,
  focusInputTrigger = 0,
  onToggleTask,
  onPostponeTask,
  onAddTask,
  onBack,
}: TasksScreenProps) {
  const [childFilter, setChildFilter] = useState<ChildFilter>('todos');
  const [newTitle, setNewTitle] = useState('');
  const inputRef = useRef<HTMLInputElement>(null);
  const reduced = usePrefersReducedMotion();

  useEffect(() => {
    if (!focusInputTrigger) return;
    const id = window.setTimeout(() => {
      inputRef.current?.focus();
    }, 180);
    return () => window.clearTimeout(id);
  }, [focusInputTrigger]);

  const filteredTasks = tasks.filter(
    (t) => childFilter === 'todos' || t.child === childFilter || t.child === 'todos'
  );

  const pendingCount = filteredTasks.filter((t) => !t.done).length;
  const completedCount = filteredTasks.length - pendingCount;
  const completedFraction =
    filteredTasks.length > 0 ? completedCount / filteredTasks.length : 0;

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = newTitle.trim();
    if (!trimmed) return;
    triggerAndroidHaptic('confirm');
    onAddTask(trimmed, childFilter);
    setNewTitle('');
  };

  return (
    <div className="pb-[264px]">
      <ScreenHeader
        title="Tareas y pendientes"
        subtitle={`${pendingCount} pendientes del hogar y de los niños`}
        onBack={onBack}
      />

      <div className="px-4 pt-4 space-y-5">
        {/* Quick-add bar */}
        <StaggerItem index={0} tier="primary">
          <form onSubmit={handleSubmit} className="flex items-center gap-2">
            <input
              ref={inputRef}
              type="text"
              value={newTitle}
              onChange={(e) => setNewTitle(e.target.value)}
              placeholder="Agregar pendiente..."
              aria-label="Agregar nuevo pendiente"
              className="ui-input-md flex-1 h-12 type-body-sm"
            />
            <button
              type="submit"
              disabled={!newTitle.trim()}
              aria-label="Agregar tarea"
              className="press-spring w-12 h-12 rounded-2xl ui-glass-btn-primary active:shadow-none disabled:opacity-40 text-white flex items-center justify-center shrink-0 cursor-pointer"
            >
              <Plus className="w-5 h-5" />
            </button>
          </form>
        </StaggerItem>

        {/* Live animated task progress strip */}
        {filteredTasks.length > 0 && (
          <StaggerItem index={1} tier="hero">
            <div className="ui-card p-4 space-y-2">
              <div className="flex items-center justify-between gap-2 flex-wrap">
                <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD]">
                  Progreso de esta lista
                </span>
                <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums">
                  <AnimatedCount value={completedCount} durationMs={320} /> de{' '}
                  {filteredTasks.length} listas ·{' '}
                  <AnimatedCount value={pendingCount} durationMs={320} />{' '}
                  {pendingCount === 1 ? 'pendiente' : 'pendientes'}
                </span>
              </div>
              <AnimatedBar
                fraction={completedFraction}
                delay={0.14}
                heightClassName="h-2"
                ariaLabel="Progreso de tareas completadas"
              />
              <p className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] pt-0.5">
                Desliza → para completar · Desliza ← para posponer a mañana
              </p>
            </div>
          </StaggerItem>
        )}

        {/* Celebratory banner if every task in this view is checked off */}
        {filteredTasks.length > 0 && pendingCount === 0 && (
          <StaggerItem index={1} tier="primary">
            <EmptyStateCard
              variant="tasks"
              compact
              title="¡Todo al día!"
              description="Completaste todos los pendientes de esta lista. ¡Buen trabajo en equipo!"
            />
          </StaggerItem>
        )}

        {/* Swipeable Task List */}
        <StaggerItem index={2} tier="secondary">
          {filteredTasks.length === 0 ? (
            <EmptyStateCard
              variant="tasks"
              title="Sin pendientes en esta vista"
              description="Agrega un recordatorio arriba para mantener la semana en orden."
            />
          ) : (
            <div className="space-y-2.5">
              {filteredTasks.map((task, idx) => {
                const CategoryIcon = getTaskCategoryIcon(task.category);
                return (
                  <SwipeActionRow
                    key={task.id}
                    borderRadiusClass="rounded-[24px]"
                    rightSwipeAction={{
                      label: task.done ? 'Reabrir' : 'Completar',
                      Icon: Check,
                      tone: 'blue',
                      onTrigger: () => onToggleTask(task.id),
                    }}
                    leftSwipeAction={
                      onPostponeTask && !task.done
                        ? {
                            label: 'Para mañana',
                            Icon: Clock,
                            tone: 'amber',
                            onTrigger: () => onPostponeTask(task.id),
                          }
                        : undefined
                    }
                  >
                    <motion.button
                      type="button"
                      initial={reduced ? false : { opacity: 0, y: 8 }}
                      animate={{ opacity: 1, y: 0 }}
                      transition={{
                        duration: reduced ? 0 : 0.24,
                        delay: reduced ? 0 : Math.min(idx * 0.05, 0.24),
                        ease: EASE_OUT_SOFT,
                      }}
                      onClick={() => {
                        triggerAndroidHaptic('confirm');
                        onToggleTask(task.id);
                      }}
                      className="ui-card press-spring w-full min-h-[68px] flex items-start gap-3.5 text-left cursor-pointer"
                    >
                      <motion.span
                        key={`${task.id}-${task.done ? 'done' : 'todo'}`}
                        initial={reduced ? false : { scale: task.done ? 0.68 : 0.92 }}
                        animate={{ scale: 1 }}
                        transition={
                          reduced
                            ? { duration: 0 }
                            : task.done
                              ? { type: 'spring', stiffness: 540, damping: 18, mass: 0.65 }
                              : SPRING_TACTILE
                        }
                        className={`mt-0.5 w-6 h-6 rounded-lg border flex items-center justify-center shrink-0 transition-colors duration-150 ${
                          task.done
                            ? 'bg-[#1E3A8A] dark:bg-[#1D4ED8] border-[#1E3A8A] dark:border-[#1D4ED8] text-white'
                            : 'bg-white/80 dark:bg-[#13223D] border-[#1E3A8A]/35 dark:border-[#93C5FD]/45'
                        }`}
                      >
                        {task.done && <Check className="w-4 h-4" strokeWidth={3} />}
                      </motion.span>
                      <div className="flex-1 min-w-0">
                        <div
                          className={`type-body font-semibold transition-colors ${
                            task.done
                              ? 'line-through text-[#4E5B6B] dark:text-[#8EA3BD]'
                              : 'text-[#0B1526] dark:text-white'
                          }`}
                        >
                          {task.title}
                        </div>
                        <div className="type-body-sm text-[#465363] dark:text-[#C8D9EF] mt-1 flex items-center flex-wrap gap-x-1.5 gap-y-0.5">
                          <CategoryIcon className="w-3.5 h-3.5 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0" />
                          <span>
                            {task.category} ·{' '}
                            {task.child === 'todos' ? 'Sofía y Mateo' : CHILDREN[task.child].name} ·{' '}
                            {task.dueLabel}
                          </span>
                        </div>
                      </div>
                    </motion.button>
                  </SwipeActionRow>
                );
              })}
            </div>
          )}
        </StaggerItem>
      </div>

      {/* Android Thumb-Zone Floating Child Filter Bar */}
      <div className="fixed bottom-[86px] left-1/2 -translate-x-1/2 z-20 w-full max-w-[406px] px-3 pointer-events-none">
        <div
          role="tablist"
          aria-label="Filtrar tareas por hijo"
          className="pointer-events-auto ui-glass-nav rounded-full p-1 flex items-center gap-1"
        >
          {(
            [
              { id: 'todos', label: 'Todos' },
              { id: 'sofia', label: 'Sofía' },
              { id: 'mateo', label: 'Mateo' },
            ] as { id: ChildFilter; label: string }[]
          ).map((tab) => {
            const active = childFilter === tab.id;
            return (
              <button
                key={tab.id}
                type="button"
                role="tab"
                aria-selected={active}
                onClick={() => {
                  triggerAndroidHaptic('tap');
                  setChildFilter(tab.id);
                }}
                className={`press-spring flex-1 min-h-[38px] rounded-full font-display font-bold text-[0.78rem] transition-colors cursor-pointer ${
                  active
                    ? 'ui-glass-btn-primary text-white'
                    : 'text-[#2A384D] dark:text-[#C8D9EF]'
                }`}
              >
                {tab.label}
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
}
