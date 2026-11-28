import {
  Activity,
  Bell,
  BookOpen,
  Calendar,
  Check,
  Clock,
  GraduationCap,
  Info,
  Palette,
  Star,
  type LucideIcon,
} from 'lucide-react';
import { motion } from 'motion/react';
import { useState } from 'react';
import { ChildAvatar } from '../components/ChildAvatar';
import { ChildFilterTabs } from '../components/ChildFilterTabs';
import {
  AnimatedBar,
  AnimatedCount,
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  SPRING_HERO,
  SPRING_TACTILE,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { ScreenHeader } from '../components/ScreenHeader';
import { CHILDREN } from '../data/mockData';
import type { ChildId, ChildSchoolRecord } from '../types';

interface SchoolScreenProps {
  schoolRecords: Record<ChildId, ChildSchoolRecord>;
  onToggleHomework: (childId: ChildId, homeworkId: string) => void;
  onBack: () => void;
}

function getHighlightIcon(activity: string): LucideIcon {
  const lower = activity.toLowerCase();
  if (lower.includes('lectura') || lower.includes('libro') || lower.includes('cuento')) {
    return BookOpen;
  }
  if (lower.includes('natación') || lower.includes('deport') || lower.includes('educación física')) {
    return Activity;
  }
  if (lower.includes('arte') || lower.includes('pintura') || lower.includes('dibujo') || lower.includes('música')) {
    return Palette;
  }
  if (lower.includes('reporte') || lower.includes('estrella') || lower.includes('logro')) {
    return Star;
  }
  return Calendar;
}

export function SchoolScreen({
  schoolRecords,
  onToggleHomework,
  onBack,
}: SchoolScreenProps) {
  const [selectedChild, setSelectedChild] = useState<ChildId>('sofia');
  const reduced = usePrefersReducedMotion();
  const child = CHILDREN[selectedChild];
  const record = schoolRecords[selectedChild];

  const averageNum =
    record.grades.length > 0
      ? record.grades.reduce((acc, g) => acc + g.score, 0) / record.grades.length
      : 0;

  const doneHwCount = record.homework.filter((hw) => hw.done).length;
  const hwFraction = record.homework.length > 0 ? doneHwCount / record.homework.length : 0;

  return (
    <div className="pb-[220px]">
      <ScreenHeader
        title="Escuela"
        subtitle="Horarios, tareas, calificaciones y avisos"
        onBack={onBack}
      />

      <div className="px-4 pt-4 space-y-6">
        <StaggerItem index={0} tier="subtle">
          <ChildFilterTabs
            value={selectedChild}
            onChange={(v) => setSelectedChild(v === 'mateo' ? 'mateo' : 'sofia')}
            hideTodos
          />
        </StaggerItem>

        {/* School Overview */}
        <StaggerItem key={`overview-${selectedChild}`} index={0} tier="hero">
          <section className="ui-card p-4 space-y-4">
            <div className="flex items-center gap-4">
              <ChildAvatar
                key={selectedChild}
                childId={selectedChild}
                size="md"
                animateEntry
                gentleFloat
              />
              <div className="min-w-0">
                <h2 className="type-card text-[#1E3A8A] dark:text-[#93C5FD]">
                  {child.name} · {record.grade}
                </h2>
                <p className="type-body-sm text-[#465363] dark:text-[#A5B9D2] mt-1">
                  {record.schoolName} · {record.teacher}
                </p>
              </div>
            </div>

            <div className="ui-surface-muted p-4 type-body-sm text-[#1F2933] dark:text-[#E8EEF6] flex items-center gap-2">
              <Clock className="w-4 h-4 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0" />
              <span>{record.scheduleSummary}</span>
            </div>

            <div className="grid grid-cols-2 gap-2">
              {record.weeklyHighlights.map((item, idx) => {
                const HighlightIcon = getHighlightIcon(item.activity);
                const isSecondRow = idx >= 2;
                const delay = isSecondRow ? 0.16 + (idx - 2) * 0.065 : 0.05 + idx * 0.055;
                return (
                  <motion.div
                    key={item.day}
                    initial={reduced ? false : { opacity: 0, y: isSecondRow ? 12 : 8, scale: 0.97 }}
                    animate={{ opacity: 1, y: 0, scale: 1 }}
                    transition={
                      reduced
                        ? { duration: 0 }
                        : isSecondRow
                          ? { duration: 0.28, delay, ease: EASE_EMPHATIC }
                          : { ...SPRING_HERO, delay, opacity: { duration: 0.2, delay } }
                    }
                    className="ui-surface-muted p-4 space-y-1"
                  >
                    <div className="type-label text-[#1E3A8A] dark:text-[#93C5FD] flex items-center gap-1.5">
                      <HighlightIcon className="w-3.5 h-3.5 shrink-0" />
                      <span>{item.day}</span>
                    </div>
                    <div className="type-body-sm text-[#1F2933] dark:text-[#D5DFEC]">
                      {item.activity}
                    </div>
                  </motion.div>
                );
              })}
            </div>
          </section>
        </StaggerItem>

        {/* Tareas escolares */}
        <StaggerItem key={`hw-${selectedChild}`} index={1} tier="primary">
          <section className="ui-card p-4 space-y-4">
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD] min-w-0">
                <BookOpen className="w-5 h-5 shrink-0" />
                <h3 className="type-section">Tareas escolares</h3>
              </div>
              <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums shrink-0">
                <AnimatedCount value={doneHwCount} durationMs={320} />/{record.homework.length}{' '}
                listas
              </span>
            </div>

            <AnimatedBar
              fraction={hwFraction}
              delay={0.14}
              heightClassName="h-1.5"
              ariaLabel="Progreso de tareas escolares"
            />

            <div className="space-y-2">
              {record.homework.map((hw, idx) => (
                <motion.button
                  key={hw.id}
                  type="button"
                  initial={reduced ? false : { opacity: 0, y: 8 }}
                  animate={{ opacity: 1, y: 0 }}
                  transition={{
                    duration: reduced ? 0 : 0.24,
                    delay: reduced ? 0 : 0.06 + idx * 0.055,
                    ease: EASE_OUT_SOFT,
                  }}
                  onClick={() => onToggleHomework(selectedChild, hw.id)}
                  className="ui-card-interactive !rounded-xl !bg-[#F8F3EB] dark:!bg-[#192C4D] w-full min-h-[56px] p-4 flex items-start gap-4 text-left cursor-pointer"
                >
                  <motion.span
                    key={`${hw.id}-${hw.done ? 'done' : 'todo'}`}
                    initial={reduced ? false : { scale: hw.done ? 0.68 : 0.92 }}
                    animate={{ scale: 1 }}
                    transition={
                      reduced
                        ? { duration: 0 }
                        : hw.done
                          ? { type: 'spring', stiffness: 540, damping: 18, mass: 0.65 }
                          : SPRING_TACTILE
                    }
                    className={`mt-0.5 w-6 h-6 rounded-lg border flex items-center justify-center shrink-0 transition-colors duration-150 ${
                      hw.done
                        ? 'bg-[#1E3A8A] dark:bg-[#1D4ED8] border-[#1E3A8A] dark:border-[#1D4ED8] text-white'
                        : 'bg-white dark:bg-[#13223D] border-[#1E3A8A]/35 dark:border-[#93C5FD]/45'
                    }`}
                  >
                    {hw.done && <Check className="w-4 h-4" strokeWidth={3} />}
                  </motion.span>
                  <div className="min-w-0 flex-1">
                    <div className="type-label text-[#1E3A8A] dark:text-[#93C5FD]">
                      {hw.subject} · Entrega: {hw.dueDate}
                    </div>
                    <div
                      className={`type-body-sm font-semibold mt-1 transition-colors ${
                        hw.done
                          ? 'line-through text-[#4E5B6B] dark:text-[#8EA3BD]'
                          : 'text-[#1F2933] dark:text-[#F4F1EA]'
                      }`}
                    >
                      {hw.title}
                    </div>
                  </div>
                </motion.button>
              ))}
            </div>
          </section>
        </StaggerItem>

        {/* Calificaciones — Animated average + per-subject GPU progress bars */}
        <StaggerItem key={`grades-${selectedChild}`} index={2} tier="secondary">
          <section className="ui-card p-4 space-y-4">
            <div className="flex items-start justify-between gap-2">
              <div className="flex items-center gap-2 text-[#1E3A8A] dark:text-[#93C5FD] min-w-0">
                <GraduationCap className="w-5 h-5 shrink-0" />
                <h3 className="type-section">Calificaciones (1.er trimestre)</h3>
              </div>
              <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums shrink-0 pt-1">
                Prom. <AnimatedCount value={averageNum} decimals={1} durationMs={520} />
              </span>
            </div>
            <div className="divide-y divide-[#1E3A8A]/10 dark:divide-[#93C5FD]/14">
              {record.grades.map((g, idx) => (
                <motion.div
                  key={`${selectedChild}-${g.subject}`}
                  initial={reduced ? false : { opacity: 0, y: 8 }}
                  animate={{ opacity: 1, y: 0 }}
                  transition={{
                    duration: reduced ? 0 : 0.24,
                    delay: reduced ? 0 : 0.06 + idx * 0.055,
                    ease: EASE_OUT_SOFT,
                  }}
                  className="py-3 first:pt-0 last:pb-0 space-y-2"
                >
                  <div className="flex items-center justify-between gap-4">
                    <div className="min-w-0">
                      <div className="type-body-sm font-semibold text-[#1F2933] dark:text-[#F4F1EA]">
                        {g.subject}
                      </div>
                      <div className="type-body-sm text-[#465363] dark:text-[#A5B9D2] mt-0.5">
                        {g.remark}
                      </div>
                    </div>
                    <span className="type-card text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums shrink-0">
                      <AnimatedCount value={g.score} decimals={1} durationMs={520} />
                    </span>
                  </div>
                  <AnimatedBar
                    fraction={g.score / 10}
                    delay={0.1 + idx * 0.055}
                    heightClassName="h-1.5"
                    ariaLabel={`Calificación en ${g.subject}`}
                  />
                </motion.div>
              ))}
            </div>
          </section>
        </StaggerItem>

        {/* Avisos escolares — amber strictly reserved for notices/alerts */}
        <StaggerItem key={`notices-${selectedChild}`} index={3} tier="subtle">
          <section className="ui-card p-4 space-y-4">
            <div className="flex items-center gap-2">
              <Bell className="w-5 h-5 text-[#92400E] dark:text-[#FDE68A] shrink-0" />
              <h3 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">Avisos escolares</h3>
            </div>
            <div className="space-y-2">
              {record.notices.map((not) => (
                <div key={not.id} className="ui-surface-amber rounded-xl p-4 space-y-1">
                  <div className="type-card text-[#1F2933] dark:text-[#F4F1EA] flex items-start gap-2">
                    <Info className="w-4 h-4 text-[#92400E] dark:text-[#FDE68A] shrink-0 mt-1" />
                    <span>{not.title}</span>
                  </div>
                  <div className="type-label text-[#92400E] dark:text-[#FDE68A]">{not.date}</div>
                  <p className="type-body-sm text-[#374151] dark:text-[#E5E0D5]">{not.detail}</p>
                </div>
              ))}
            </div>
          </section>
        </StaggerItem>
      </div>
    </div>
  );
}

