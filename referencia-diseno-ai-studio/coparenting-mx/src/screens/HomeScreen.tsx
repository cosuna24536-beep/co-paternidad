import {
  ArrowRight,
  Backpack,
  BarChart3,
  Bell,
  Bike,
  BookHeart,
  Calendar,
  CalendarClock,
  Check,
  CheckCircle2,
  CheckSquare,
  ChevronRight,
  Clock,
  FolderOpen,
  GraduationCap,
  HeartPulse,
  Leaf,
  MapPin,
  MessageCircle,
  MessageSquareShare,
  Pencil,
  Settings,
  Sparkles,
  Stethoscope,
  Utensils,
  Wallet,
  type LucideIcon,
} from 'lucide-react';
import { motion } from 'motion/react';
import { PullToRefreshContainer } from '../components/AndroidMobilePrimitives';
import { BrandLogo } from '../components/BrandLogo';
import { ChildAvatar } from '../components/ChildAvatar';
import { FinancialHealthCard } from '../components/FinancialHealthCard';
import {
  AnimatedBar,
  AnimatedCount,
  AnimatedInlineCheck,
  CelebrationSparkles,
  CountUpMxn,
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  EmptyStateCard,
  HapticButton,
  REDUCED_FADE_TRANSITION,
  SPRING_HERO,
  SPRING_SHARED,
  SPRING_TACTILE,
  StaggerItem,
  usePrefersReducedMotion,
} from '../components/MotionPrimitives';
import { CHILDREN, FAMILY_INFO } from '../data/mockData';
import { UI_CONTROL_CLASSES } from '../theme/designTokens';
import type {
  AgendaItem,
  ChecklistItem,
  ChildFilter,
  DiaryEntry,
  Expense,
  ScreenId,
} from '../types';
import { triggerAndroidHaptic } from '../utils/androidMobile';
import { computeAdjustedBalance } from '../utils/financialHealth';

interface HomeScreenProps {
  childFilter: ChildFilter;
  onChangeChildFilter: (next: ChildFilter) => void;
  checklist: ChecklistItem[];
  onToggleChecklist: (id: string) => void;
  agenda: AgendaItem[];
  onToggleAgenda: (id: string) => void;
  expenses: Expense[];
  partialPaidMxn?: number;
  isSettleOpen?: boolean;
  diaryEntries: DiaryEntry[];
  handoffConfirmedAt?: string | null;
  onConfirmHandoff?: () => void;
  onOpenEmergencyKit?: () => void;
  onOpenWhatsAppShare?: (mode: 'balance' | 'semana') => void;
  onRefresh?: () => void;
  onNavigate: (screen: ScreenId) => void;
  onOpenNextExchange?: () => void;
  onOpenSettle: () => void;
  onOpenSettings: () => void;
  unreadNotifications: number;
  unreadMessages?: number;
  onOpenNotifications: () => void;
}

const QUICK_SECTIONS: { id: ScreenId; label: string; Icon: LucideIcon }[] = [
  { id: 'salud', label: 'Salud', Icon: Stethoscope },
  { id: 'escuela', label: 'Escuela', Icon: GraduationCap },
  { id: 'documentos', label: 'Documentos', Icon: FolderOpen },
  { id: 'tareas', label: 'Tareas', Icon: CheckSquare },
  { id: 'diario', label: 'Diario', Icon: BookHeart },
  { id: 'reportes', label: 'Reportes', Icon: BarChart3 },
];

function getAgendaIcon(emoji: string): LucideIcon {
  switch (emoji) {
    case '🥞':
      return Utensils;
    case '🚲':
      return Bike;
    case '✏️':
      return Pencil;
    case '🎒':
      return Backpack;
    default:
      return Calendar;
  }
}

export function HomeScreen({
  childFilter,
  onChangeChildFilter,
  checklist,
  onToggleChecklist,
  agenda,
  onToggleAgenda,
  expenses,
  partialPaidMxn = 0,
  isSettleOpen = false,
  diaryEntries,
  handoffConfirmedAt = null,
  onConfirmHandoff,
  onOpenEmergencyKit,
  onOpenWhatsAppShare,
  onRefresh,
  onNavigate,
  onOpenNextExchange,
  onOpenSettle,
  onOpenSettings,
  unreadNotifications,
  unreadMessages = 0,
  onOpenNotifications,
}: HomeScreenProps) {
  const reduced = usePrefersReducedMotion();

  const filteredChecklist = checklist.filter(
    (item) => childFilter === 'todos' || item.child === 'todos' || item.child === childFilter
  );
  const filteredAgenda = agenda.filter(
    (item) => childFilter === 'todos' || item.child === 'todos' || item.child === childFilter
  );

  const totalBalance = computeAdjustedBalance(expenses, partialPaidMxn, childFilter);
  const sofiaBalanceNet = totalBalance.sofiaNetForMama;
  const mateoBalanceNet = totalBalance.mateoNetForMama;

  const featuredDiary =
    diaryEntries.find((d) =>
      childFilter === 'todos' ? d.isCelebration : d.childId === childFilter
    ) ?? diaryEntries[0];

  const completedChecklistCount = filteredChecklist.filter((c) => c.checked).length;
  const checklistFraction =
    filteredChecklist.length > 0 ? completedChecklistCount / filteredChecklist.length : 0;

  const custodyHeading =
    childFilter === 'sofia'
      ? 'Hoy Sofía está con Mamá'
      : childFilter === 'mateo'
        ? 'Hoy Mateo está con Mamá'
        : 'Hoy los niños están con Mamá';

  return (
    <PullToRefreshContainer
      onRefresh={() => onRefresh?.()}
      refreshLabel="Actualizando tu día..."
    >
    <div className="px-4 pt-6 pb-[264px] space-y-6">
      {/* Greeting Header with brand lockup and 1-tap Android emergency/notifications controls */}
      <motion.header
        initial={reduced ? false : { opacity: 0, y: 10 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: reduced ? 0 : 0.28, ease: EASE_EMPHATIC }}
        className="space-y-3"
      >
        <div className="flex items-center justify-between gap-2">
          <BrandLogo
            variant="lockup"
            size={32}
            textClassName="type-card font-display font-bold tracking-tight text-[#1E3A8A] dark:text-[#93C5FD]"
          />
          <div className="flex items-center gap-1.5 shrink-0">
            {onOpenEmergencyKit && (
              <button
                type="button"
                onClick={() => {
                  triggerAndroidHaptic('warning');
                  onOpenEmergencyKit();
                }}
                aria-label="Abrir Modo Emergencia y Botiquín"
                title="Emergencia / Botiquín"
                className="press-spring min-w-[44px] min-h-[44px] px-2.5 rounded-2xl bg-[#FFF0EB]/85 dark:bg-[#4A1D15]/85 backdrop-blur-xl border border-[#EA580C]/35 text-[#B83B1F] dark:text-[#FFA28B] flex items-center justify-center gap-1 cursor-pointer shadow-sm"
              >
                <HeartPulse className="w-4 h-4 shrink-0" />
                <span className="font-display font-bold text-[0.72rem]">SOS</span>
              </button>
            )}
            <button
              type="button"
              onClick={() => {
                triggerAndroidHaptic('tap');
                onOpenNotifications();
              }}
              aria-label={
                unreadNotifications > 0
                  ? `Abrir notificaciones (${unreadNotifications} sin leer)`
                  : 'Abrir notificaciones'
              }
              title="Notificaciones"
              className="press-spring ui-glass-icon-btn relative min-w-[44px] min-h-[44px] rounded-2xl flex items-center justify-center text-[#1E3A8A] dark:text-[#93C5FD] cursor-pointer"
            >
              <Bell className="w-5 h-5" />
              {unreadNotifications > 0 && (
                <motion.span
                  key={unreadNotifications}
                  initial={reduced ? false : { scale: 0.65 }}
                  animate={{ scale: 1 }}
                  transition={reduced ? { duration: 0 } : SPRING_TACTILE}
                  aria-hidden="true"
                  className="absolute top-1 right-1 min-w-[17px] h-[17px] px-1 rounded-full bg-[#B45309] text-white text-[10px] font-bold leading-none flex items-center justify-center tabular-nums ring-2 ring-white/85 dark:ring-[#13223D]"
                >
                  {unreadNotifications}
                </motion.span>
              )}
            </button>
            <button
              type="button"
              onClick={() => {
                triggerAndroidHaptic('tap');
                onOpenSettings();
              }}
              aria-label="Abrir ajustes y apariencia"
              title="Ajustes"
              className="press-spring ui-glass-icon-btn min-w-[44px] min-h-[44px] rounded-2xl flex items-center justify-center text-[#1E3A8A] dark:text-[#93C5FD] cursor-pointer"
            >
              <Settings className="w-5 h-5" />
            </button>
            <button
              type="button"
              onClick={() => {
                triggerAndroidHaptic('tap');
                onNavigate('ia');
              }}
              aria-label="Abrir asistente de coparentalidad"
              title="Asistente IA"
              className="press-spring ui-glass-icon-btn min-w-[44px] min-h-[44px] rounded-2xl flex items-center justify-center text-[#1E3A8A] dark:text-[#93C5FD] cursor-pointer"
            >
              <Sparkles className="w-5 h-5" />
            </button>
          </div>
        </div>

        <div className="min-w-0">
          <p className="type-body-sm font-medium text-[#465363] dark:text-[#B8C9DF]">
            {FAMILY_INFO.todayFormatted}
          </p>
          <h1 className="type-display text-[#1E3A8A] dark:text-[#93C5FD] mt-1">
            Hola, {FAMILY_INFO.currentUser}
          </h1>
        </div>
      </motion.header>

      {/* 1-Tap Pocket Check-In Card: Entrega / Recogida de hoy */}
      {onConfirmHandoff && (
        <StaggerItem index={0} tier="primary">
          <section
            aria-label="Confirmación rápida de entrega o recogida"
            className="ui-card space-y-3"
          >
            <div className="flex items-center justify-between gap-2">
              <div className="flex items-center gap-2.5 min-w-0">
                <span className="w-10 h-10 rounded-xl bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1D4ED8] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
                  <MapPin className="w-5 h-5" />
                </span>
                <div className="min-w-0">
                  <div className="type-section-label text-[#1E3A8A] dark:text-[#93C5FD]">
                    Entrega / Recogida de hoy
                  </div>
                  <div className="type-body-sm font-bold text-[#0B1526] dark:text-white truncate">
                    Primaria Benito Juárez · Puerta Norte
                  </div>
                </div>
              </div>
              {handoffConfirmedAt && (
                <span className="ui-chip-sm bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#BFDBFE] type-label tabular-nums shrink-0">
                  <Clock className="w-3.5 h-3.5 shrink-0" />
                  <span>{handoffConfirmedAt}</span>
                </span>
              )}
            </div>

            <HapticButton
              type="button"
              onClick={() => {
                triggerAndroidHaptic('confirm');
                onConfirmHandoff();
              }}
              className={`${UI_CONTROL_CLASSES.buttonMd} w-full type-body-sm font-bold ${
                handoffConfirmedAt
                  ? 'ui-glass-btn-secondary'
                  : 'ui-glass-btn-primary'
              }`}
            >
              <CheckCircle2 className="w-4 h-4 shrink-0" />
              <span>
                {handoffConfirmedAt
                  ? `Confirmado a las ${handoffConfirmedAt} · Tocar para actualizar`
                  : 'Ya los recogí / Ya llegué'}
              </span>
            </HapticButton>
          </section>
        </StaggerItem>
      )}

      {/* Focal Anchor Card: Hoy los niños están con Mamá — Shared child-filter continuity */}
      <StaggerItem index={0} tier="hero">
        <motion.section
          layout={!reduced}
          transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
          className="relative overflow-hidden ui-glass-hero text-white p-4"
        >
          <div className="relative z-10 space-y-4">
            <div className="space-y-1">
              <div className="type-label text-[#DCEBFE] flex items-center gap-2">
                <span className="inline-flex items-center gap-1.5">
                  <Leaf className="w-3.5 h-3.5 shrink-0" />
                  <span>Fin de semana en casa</span>
                </span>
                <span aria-hidden="true">·</span>
                <span>Dom 22 nov</span>
              </div>
              <motion.h2
                key={childFilter}
                initial={reduced ? { opacity: 0 } : { opacity: 0, y: 4 }}
                animate={{ opacity: 1, y: 0 }}
                transition={reduced ? REDUCED_FADE_TRANSITION : { duration: 0.22, ease: EASE_EMPHATIC }}
                className="type-section text-white"
              >
                {custodyHeading}
              </motion.h2>
              <p className="type-body-sm text-white/90">
                Con tranquilidad en casa hasta mañana a la salida de la escuela.
              </p>
            </div>

            <div className="flex flex-wrap items-center justify-between gap-4 pt-2 border-t border-white/15">
              <div className="flex flex-wrap items-center gap-4">
                {(childFilter === 'todos' || childFilter === 'sofia') && (
                  <motion.div
                    layout={!reduced}
                    layoutId={reduced ? undefined : 'child-view-sofia'}
                    transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
                    className="flex items-center gap-2"
                  >
                    <ChildAvatar
                      childId="sofia"
                      size="md"
                      ringClassName="ring-2 ring-white/90"
                      animateEntry
                      gentleFloat
                    />
                    <div>
                      <div className="type-body-sm font-bold text-white leading-tight">
                        {CHILDREN.sofia.name}
                      </div>
                      <div className="type-label text-white/85">{CHILDREN.sofia.age} años</div>
                    </div>
                  </motion.div>
                )}
                {(childFilter === 'todos' || childFilter === 'mateo') && (
                  <motion.div
                    layout={!reduced}
                    layoutId={reduced ? undefined : 'child-view-mateo'}
                    transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
                    className="flex items-center gap-2"
                  >
                    <ChildAvatar
                      childId="mateo"
                      size="md"
                      ringClassName="ring-2 ring-white/90"
                      animateEntry
                      gentleFloat
                    />
                    <div>
                      <div className="type-body-sm font-bold text-white leading-tight">
                        {CHILDREN.mateo.name}
                      </div>
                      <div className="type-label text-white/85">{CHILDREN.mateo.age} años</div>
                    </div>
                  </motion.div>
                )}
              </div>

              <button
                type="button"
                onClick={() => onNavigate('calendario')}
                className="group press-spring min-h-[48px] px-2 type-body-sm font-semibold text-white hover:underline underline-offset-4 flex items-center gap-1 whitespace-nowrap shrink-0 cursor-pointer"
              >
                <span>Ver mes</span>
                <ArrowRight className="w-4 h-4 transition-transform duration-200 group-hover:translate-x-0.5" />
              </button>
            </div>
          </div>
        </motion.section>
      </StaggerItem>

      {/* Telehealth-modeled Upcoming Appointment Card → Próxima entrega (Shared Element → Calendario) */}
      <motion.section
        layout={!reduced}
        layoutId={reduced ? undefined : 'shared-next-exchange'}
        transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
        aria-label="Próxima entrega"
        className="ui-card space-y-4"
      >
          <div className="flex items-start justify-between gap-3 flex-wrap">
            <div className="flex items-start gap-3 min-w-0 flex-1">
              <div className="w-11 h-11 rounded-xl bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
                <CalendarClock className="w-5 h-5" />
              </div>
              <div className="min-w-0">
                <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  Próxima entrega
                </div>
                <h3 className="type-card text-[#1F2933] dark:text-[#F4F1EA] mt-0.5">
                  Papá recoge a los niños
                </h3>
                <p className="type-body-sm text-[#465363] dark:text-[#C8D6E8] mt-0.5">
                  Ahora con Mamá (Mariana) · Entrega a Papá (Carlos)
                </p>
              </div>
            </div>

            <span className="ui-chip-sm bg-[#EBF2FF]/80 dark:bg-[#1D355C]/78 border border-[#1E3A8A]/16 dark:border-[#93C5FD]/26 text-[#1E3A8A] dark:text-[#A5CEFE] type-label shrink-0">
              <AnimatedInlineCheck size={15} />
              <span>Confirmado</span>
            </span>
          </div>

          <div className="ui-surface-muted p-4 space-y-2.5">
            <div className="flex items-start gap-2.5 type-body-sm font-semibold text-[#1F2933] dark:text-[#F4F1EA]">
              <Calendar className="w-4 h-4 text-[#1E3A8A] dark:text-[#93C5FD] mt-0.5 shrink-0" />
              <span>Lunes 23 de noviembre · 6:00 p.m.</span>
            </div>
            <div className="flex items-start gap-2.5 type-body-sm text-[#465363] dark:text-[#C8D6E8]">
              <MapPin className="w-4 h-4 text-[#4E5B6B] dark:text-[#9DB3CE] mt-0.5 shrink-0" />
              <span>En la escuela · Primaria Benito Juárez, Puerta Norte</span>
            </div>
          </div>

          {/* Protocol & Interactive Checklist */}
          <div className="space-y-2">
            <div className="flex items-center justify-between gap-2">
              <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD]">
                Protocolo · Qué llevar (mochila, tarea, chamarra)
              </span>
              <span className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums shrink-0">
                <AnimatedCount value={completedChecklistCount} durationMs={320} />/
                {filteredChecklist.length} listo
              </span>
            </div>

            <AnimatedBar
              fraction={checklistFraction}
              delay={0.18}
              heightClassName="h-1.5"
              ariaLabel="Progreso del protocolo de entrega"
            />

            <div className="space-y-2 pt-1">
              {filteredChecklist.map((item) => (
                <button
                  key={item.id}
                  type="button"
                  onClick={() => onToggleChecklist(item.id)}
                  className="press-spring w-full min-h-[48px] px-4 py-2 rounded-xl ui-surface-muted hover:border-[#1E3A8A]/28 dark:hover:border-[#93C5FD]/35 hover:shadow-[0_4px_12px_rgba(30,58,138,0.08)] dark:hover:shadow-[0_4px_14px_rgba(0,0,0,0.34)] active:shadow-[0_1px_2px_rgba(30,58,138,0.08)] flex items-center gap-4 text-left cursor-pointer"
                >
                  <motion.span
                    key={`${item.id}-${item.checked ? 'on' : 'off'}`}
                    initial={reduced ? false : { scale: item.checked ? 0.68 : 0.92 }}
                    animate={{ scale: 1 }}
                    transition={
                      reduced
                        ? { duration: 0 }
                        : item.checked
                          ? { type: 'spring', stiffness: 540, damping: 18, mass: 0.65 }
                          : SPRING_TACTILE
                    }
                    className={`w-5 h-5 rounded-md flex items-center justify-center border transition-colors duration-150 shrink-0 ${
                      item.checked
                        ? 'bg-[#1E3A8A] dark:bg-[#2563EB] border-[#1E3A8A] dark:border-[#2563EB] text-white'
                        : 'bg-white dark:bg-[#13223D] border-[#1E3A8A]/35 dark:border-[#93C5FD]/45'
                    }`}
                  >
                    {item.checked && <Check className="w-3.5 h-3.5" strokeWidth={3} />}
                  </motion.span>
                  <span
                    className={`type-body-sm font-medium transition-colors ${
                      item.checked
                        ? 'line-through text-[#4E5B6B] dark:text-[#9DB3CE]'
                        : 'text-[#1F2933] dark:text-[#F4F1EA]'
                    }`}
                  >
                    {item.label}
                  </span>
                </button>
              ))}
            </div>
          </div>

          <button
            type="button"
            onClick={() => (onOpenNextExchange ? onOpenNextExchange() : onNavigate('calendario'))}
            className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} w-full type-body-sm`}
          >
            <span>Ver entrega en Calendario</span>
            <ArrowRight className="w-4 h-4 shrink-0" />
          </button>
      </motion.section>

      {/* Tu día, en orden — staggered timeline */}
      <StaggerItem index={2} tier="secondary">
        <section className="space-y-2">
          <div className="flex items-center justify-between">
            <h3 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
              Tu día, en orden
            </h3>
            <button
              type="button"
              onClick={() => onNavigate('tareas')}
              className="press-spring min-h-[48px] px-2 type-body-sm font-semibold text-[#1E3A8A] dark:text-[#93C5FD] hover:underline flex items-center cursor-pointer"
            >
              Ver tareas
            </button>
          </div>

          {filteredAgenda.length === 0 ? (
            <EmptyStateCard
              variant="tasks"
              compact
              title="Agenda despejada por ahora"
              description="No hay actividades pendientes para este filtro hoy."
            />
          ) : (
            <div className="ui-card !p-0 divide-y divide-[#1E3A8A]/8 dark:divide-[#93C5FD]/12 overflow-hidden">
              {filteredAgenda.map((item, idx) => {
                const AgendaIcon = getAgendaIcon(item.emoji);
                return (
                  <motion.button
                    key={item.id}
                    type="button"
                    initial={reduced ? false : { opacity: 0, y: 10 }}
                    animate={{ opacity: 1, y: 0 }}
                    transition={{
                      duration: reduced ? 0 : 0.28,
                      delay: reduced ? 0 : 0.14 + idx * 0.065,
                      ease: EASE_OUT_SOFT,
                    }}
                    onClick={() => onToggleAgenda(item.id)}
                    className="press-spring w-full min-h-[64px] p-4 flex items-center gap-4 text-left hover:bg-[#F7F1E8]/70 dark:hover:bg-[#192C4D]/75 active:bg-[#EFE6D8] dark:active:bg-[#254475] cursor-pointer"
                  >
                    <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                      <AgendaIcon className="w-5 h-5" />
                    </div>
                    <div className="flex-1 min-w-0">
                      <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE] tabular-nums">
                        {item.time}
                        {item.child !== 'todos' && ` · ${CHILDREN[item.child].name}`}
                      </div>
                      <div
                        className={`type-card leading-snug mt-1 transition-colors ${
                          item.done
                            ? 'line-through text-[#4E5B6B] dark:text-[#9DB3CE]'
                            : 'text-[#1F2933] dark:text-[#F4F1EA]'
                        }`}
                      >
                        {item.title}
                      </div>
                      <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                        {item.detail}
                      </div>
                    </div>
                    <motion.span
                      key={`${item.id}-${item.done ? 'done' : 'todo'}`}
                      initial={reduced ? false : { scale: item.done ? 0.68 : 0.92 }}
                      animate={{ scale: 1 }}
                      transition={
                        reduced
                          ? { duration: 0 }
                          : item.done
                            ? { type: 'spring', stiffness: 540, damping: 18, mass: 0.65 }
                            : SPRING_TACTILE
                      }
                      className={`w-6 h-6 rounded-full border flex items-center justify-center shrink-0 transition-colors duration-150 ${
                        item.done
                          ? 'bg-[#1E3A8A] dark:bg-[#2563EB] border-[#1E3A8A] dark:border-[#2563EB] text-white'
                          : 'border-[#1E3A8A]/35 dark:border-[#93C5FD]/45 bg-white dark:bg-[#13223D]'
                      }`}
                    >
                      {item.done && <Check className="w-3.5 h-3.5" strokeWidth={3} />}
                    </motion.span>
                  </motion.button>
                );
              })}
            </div>
          )}
        </section>
      </StaggerItem>

      {/* Tarjeta de Gastos 50/50 — Shared Element → Gastos Hero Balance Card & SettleModal */}
      <motion.section
        layout={!reduced}
        layoutId={reduced ? undefined : 'balance-card-container'}
        transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
        style={{ borderRadius: 24 }}
        className="ui-card space-y-4"
      >
        <motion.div
          layout={!reduced ? 'position' : false}
          layoutId={!reduced && !isSettleOpen ? 'shared-balance-settle' : undefined}
          transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
          className="flex items-start justify-between gap-2"
        >
          <div className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
              <Wallet className="w-5 h-5" />
            </div>
            <div>
              <div className="type-section-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                Gastos compartidos 50/50
              </div>
              <div className="type-section text-[#1E3A8A] dark:text-[#93C5FD] tabular-nums mt-1">
                {totalBalance.netForMama > 0 ? (
                  <>
                    Por recibir: <CountUpMxn value={totalBalance.netForMama} />
                  </>
                ) : totalBalance.netForMama < 0 ? (
                  <>
                    Por pagar: <CountUpMxn value={totalBalance.netForMama} />
                  </>
                ) : (
                  'Al corriente · $0 MXN'
                )}
              </div>
            </div>
          </div>
        </motion.div>

          {/* Warm illustrated zero-balance celebration banner */}
          {totalBalance.pendingCount === 0 && (
            <EmptyStateCard
              variant="settled"
              compact
              title="¡Todo liquidado y en orden!"
              description="No hay saldos pendientes por cerrar entre Mariana y Carlos."
            />
          )}

          {/* Desglose por hijo — siempre suma exactamente el saldo total */}
          <motion.div
            layout={!reduced}
            layoutId={reduced ? undefined : 'balance-breakdown-grid'}
            transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
            className="grid grid-cols-2 gap-4"
          >
            {(childFilter === 'todos' || childFilter === 'sofia') && (
              <div className="ui-surface-muted p-4">
                <div className="type-body-sm font-medium text-[#465363] dark:text-[#B8C9DF]">
                  Sofía
                </div>
                <div className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  <CountUpMxn
                    value={sofiaBalanceNet}
                    prefix={sofiaBalanceNet >= 0 ? '+$' : '-$'}
                  />
                </div>
                <div className="type-label text-[#1E3A8A] dark:text-[#93C5FD] mt-1">
                  {sofiaBalanceNet > 0
                    ? 'Por recibir'
                    : sofiaBalanceNet < 0
                      ? 'Por pagar'
                      : 'Liquidado'}
                </div>
              </div>
            )}

            {(childFilter === 'todos' || childFilter === 'mateo') && (
              <div className="ui-surface-muted p-4">
                <div className="type-body-sm font-medium text-[#465363] dark:text-[#B8C9DF]">
                  Mateo
                </div>
                <div className="type-card font-bold text-[#1F2933] dark:text-[#F4F1EA] tabular-nums mt-1">
                  <CountUpMxn
                    value={mateoBalanceNet}
                    prefix={mateoBalanceNet >= 0 ? '+$' : '-$'}
                  />
                </div>
                <div className="type-label text-[#1E3A8A] dark:text-[#93C5FD] mt-1">
                  {mateoBalanceNet > 0
                    ? 'Por recibir'
                    : mateoBalanceNet < 0
                      ? 'Por pagar'
                      : 'Liquidado'}
                </div>
              </div>
            )}
          </motion.div>

          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={() => onNavigate('gastos')}
              className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonSecondary} flex-1 type-body-sm`}
            >
              Ver detalle
            </button>
            <motion.div
              layout={!reduced ? 'position' : false}
              layoutId={reduced ? undefined : 'balance-settle-cta'}
              transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_SHARED}
              className="flex-1"
            >
              <HapticButton
                type="button"
                onClick={onOpenSettle}
                disabled={totalBalance.pendingCount === 0}
                className={`${UI_CONTROL_CLASSES.buttonMd} ${UI_CONTROL_CLASSES.buttonPrimary} w-full type-body-sm`}
              >
                Liquidar
              </HapticButton>
            </motion.div>
          </div>

          {onOpenWhatsAppShare && (
            <button
              type="button"
              onClick={() => {
                triggerAndroidHaptic('tap');
                onOpenWhatsAppShare('balance');
              }}
              className="press-spring w-full min-h-[44px] px-3.5 rounded-2xl ui-surface-muted flex items-center justify-center gap-2 type-label font-bold text-[#1E3A8A] dark:text-[#93C5FD] cursor-pointer"
            >
              <MessageSquareShare className="w-4 h-4 shrink-0" />
              <span>Enviar resumen 50/50 por WhatsApp</span>
            </button>
          )}
      </motion.section>

      {/* Personal Finance pattern: Salud financiera familiar (0–100) */}
      <StaggerItem index={4} tier="primary" revealOnScroll>
        <FinancialHealthCard
          expenses={expenses}
          partialPaidMxn={partialPaidMxn}
          onNavigate={onNavigate}
        />
      </StaggerItem>

      {/* AI Assistant quick access card (in addition to header IA button) */}
      <StaggerItem index={5} tier="secondary" revealOnScroll>
        <section aria-label="Acceso rápido al Asistente IA">
          <button
            type="button"
            onClick={() => onNavigate('ia')}
            className="ui-card-interactive w-full text-left flex items-center justify-between gap-4 hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35 cursor-pointer group"
          >
            <div className="flex items-start gap-4 min-w-0">
              <div className="w-11 h-11 rounded-xl bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
                <Sparkles className="w-5 h-5" />
              </div>
              <div className="min-w-0 space-y-1">
                <div className="type-section-label text-[#1E3A8A] dark:text-[#93C5FD]">
                  Asistente IA de coparentalidad
                </div>
                <h3 className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                  Mediador, mensajes amables y sugerencias
                </h3>
                <p className="type-body-sm text-[#465363] dark:text-[#C8D6E8]">
                  Organiza la semana o redacta un mensaje sereno para Carlos en segundos.
                </p>
              </div>
            </div>
            <ChevronRight className="w-5 h-5 text-[#1E3A8A] dark:text-[#93C5FD] group-hover:translate-x-0.5 transition-transform shrink-0" />
          </button>
        </section>
      </StaggerItem>

      {/* Tarjeta de Celebración del Diario — Amber reserved strictly for celebrations */}
      {featuredDiary && (
        <StaggerItem index={6} tier="secondary" revealOnScroll>
          <section>
            <button
              type="button"
              onClick={() => onNavigate('diario')}
              className="ui-card-interactive relative w-full text-left !p-0 overflow-hidden !border-[#D97706]/30 dark:!border-[#FCD34D]/35 hover:!border-[#D97706]/55 cursor-pointer group"
            >
              {featuredDiary.isCelebration && <CelebrationSparkles />}

              {featuredDiary.image && (
                <div className="relative h-40 w-full overflow-hidden bg-[#FEF7E7] dark:bg-[#2A2112]">
                  <img
                    src={featuredDiary.image}
                    alt={featuredDiary.title}
                    referrerPolicy="no-referrer"
                    className="w-full h-full object-cover group-hover:scale-[1.03] transition-transform duration-300"
                  />
                  <div className="absolute inset-0 bg-gradient-to-t from-black/70 via-black/25 to-transparent" />
                  <div className="absolute bottom-4 left-4 right-4 text-white">
                    <div className="type-label text-[#FDE68A]">
                      ✨ Celebración del Diario · {CHILDREN[featuredDiary.childId].name}
                    </div>
                    <h3 className="type-section text-white mt-1">
                      {featuredDiary.title}
                    </h3>
                  </div>
                </div>
              )}
              <div className="p-4 flex items-center justify-between gap-4">
                <p className="type-body-sm text-[#374151] dark:text-[#D5DFEC] leading-relaxed">
                  {featuredDiary.story}
                </p>
                <ChevronRight className="w-5 h-5 text-[#92400E] dark:text-[#FCD34D] group-hover:translate-x-1 transition-transform duration-200 shrink-0" />
              </div>
            </button>
          </section>
        </StaggerItem>
      )}

      {/* Telehealth-style Service Grid: Todo lo de la familia (incluyendo Mensajes como sección principal) */}
      <StaggerItem index={7} tier="subtle" revealOnScroll>
        <section className="space-y-3" aria-label="Todo lo de la familia">
          <div>
            <h3 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
              Todo lo de la familia
            </h3>
            <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-0.5">
              Accesos rápidos a comunicación y seguimiento diario
            </p>
          </div>

          <div className="grid grid-cols-3 gap-2">
            {/* Mensajes destacado dentro de la rejilla de servicios con aviso sin leer */}
            <motion.button
              type="button"
              initial={reduced ? false : { opacity: 0, y: 12, scale: 0.98 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              transition={
                reduced
                  ? { duration: 0 }
                  : {
                      ...SPRING_HERO,
                      delay: 0.04,
                      opacity: { duration: 0.2, delay: 0.04 },
                    }
              }
              onClick={() => onNavigate('mensajes')}
              className="col-span-3 ui-card-interactive hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35 flex items-center justify-between gap-3 text-left cursor-pointer group"
            >
              <div className="flex items-center gap-3 min-w-0">
                <div className="w-11 h-11 rounded-xl bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#93C5FD] flex items-center justify-center shrink-0">
                  <MessageCircle className="w-5 h-5" />
                </div>
                <div className="min-w-0">
                  <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                    Mensajes con Carlos
                  </div>
                  <div className="type-body-sm text-[#465363] dark:text-[#C8D6E8]">
                    Comunicación directa sobre Sofía y Mateo
                  </div>
                </div>
              </div>

              <div className="flex items-center gap-2 shrink-0">
                {unreadMessages > 0 ? (
                  <span className="ui-chip-sm bg-[#FFF0EB] dark:bg-[#3A211B] text-[#B83B1F] dark:text-[#FFA28B] type-label tabular-nums">
                    {unreadMessages} sin leer
                  </span>
                ) : (
                  <span className="ui-chip-sm bg-[#EBF2FF] dark:bg-[#1D355C] text-[#1E3A8A] dark:text-[#A5CEFE] type-label">
                    Al día
                  </span>
                )}
                <ChevronRight className="w-4 h-4 text-[#1E3A8A] dark:text-[#93C5FD] group-hover:translate-x-0.5 transition-transform" />
              </div>
            </motion.button>

            {/* 6 Family Services in a balanced 3×2 icon grid */}
            {QUICK_SECTIONS.map((sec, idx) => {
              const isSecondRow = idx >= 3;
              const rowDelays = isSecondRow ? [0.24, 0.32, 0.41] : [0.08, 0.14, 0.21];
              const tileDelay = rowDelays[idx % 3];
              const SectionIcon = sec.Icon;

              return (
                <motion.button
                  key={sec.id}
                  type="button"
                  initial={
                    reduced
                      ? false
                      : isSecondRow
                        ? { opacity: 0, y: 18, scale: 0.97 }
                        : { opacity: 0, y: 14, scale: 0.96 }
                  }
                  animate={{ opacity: 1, y: 0, scale: 1 }}
                  transition={
                    reduced
                      ? { duration: 0 }
                      : isSecondRow
                        ? {
                            duration: 0.34,
                            delay: tileDelay,
                            ease: EASE_EMPHATIC,
                          }
                        : {
                            ...SPRING_HERO,
                            delay: tileDelay,
                            opacity: { duration: 0.22, delay: tileDelay },
                          }
                  }
                  onClick={() => onNavigate(sec.id)}
                  className="ui-card-interactive hover:border-[#1E3A8A]/28 dark:hover:border-[#93C5FD]/35 flex flex-col items-center justify-center gap-2 min-h-[96px] cursor-pointer"
                >
                  <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                    <SectionIcon className="w-5 h-5" />
                  </div>
                  <span className="type-label text-[#1F2933] dark:text-[#F4F1EA] text-center">
                    {sec.label}
                  </span>
                </motion.button>
              );
            })}
          </div>
        </section>
      </StaggerItem>
    </div>

    {/* Android Thumb-Zone Floating Child Filter Bar (always reachable with 1 thumb) */}
    <div className="fixed bottom-[86px] left-1/2 -translate-x-1/2 z-20 w-full max-w-[406px] px-3 pointer-events-none">
      <div
        role="tablist"
        aria-label="Filtrar por hijo en zona del pulgar"
        className="pointer-events-auto ui-glass-nav rounded-full p-1 flex items-center gap-1"
      >
        {(
          [
            { id: 'todos', label: 'Todos' },
            { id: 'sofia', label: 'Sofía (9)' },
            { id: 'mateo', label: 'Mateo (6)' },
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
                onChangeChildFilter(tab.id);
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
    </PullToRefreshContainer>
  );
}
