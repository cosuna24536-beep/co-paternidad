import {
  BarChart3,
  BookHeart,
  CheckSquare,
  ChevronRight,
  FolderOpen,
  GraduationCap,
  Monitor,
  Moon,
  Settings,
  Sparkles,
  Stethoscope,
  Sun,
  X,
  type LucideIcon,
} from 'lucide-react';
import { motion } from 'motion/react';
import { useEffect } from 'react';
import type { ScreenId } from '../types';
import { BrandLogo } from './BrandLogo';
import {
  DraggableBottomSheet,
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  SPRING_HERO,
  usePrefersReducedMotion,
} from './MotionPrimitives';
import type { AppTheme, ThemePreference } from './SettingsSheet';

interface MoreMenuSheetProps {
  open: boolean;
  activeScreen: ScreenId;
  themePreference: ThemePreference;
  resolvedTheme: AppTheme;
  onClose: () => void;
  onSelect: (screen: ScreenId) => void;
  onOpenSettings: () => void;
}

const SECTIONS: {
  id: ScreenId;
  title: string;
  subtitle: string;
  Icon: LucideIcon;
}[] = [
  {
    id: 'ia',
    title: 'Asistente IA',
    subtitle: 'Mediador, tono BIFF y sugerencias amables',
    Icon: Sparkles,
  },
  {
    id: 'salud',
    title: 'Salud',
    subtitle: 'Pediatra, vacunas, alergias y citas',
    Icon: Stethoscope,
  },
  {
    id: 'escuela',
    title: 'Escuela',
    subtitle: 'Horarios, tareas, calificaciones y avisos',
    Icon: GraduationCap,
  },
  {
    id: 'documentos',
    title: 'Documentos',
    subtitle: 'Actas, CURP y cartillas guardadas',
    Icon: FolderOpen,
  },
  {
    id: 'tareas',
    title: 'Tareas',
    subtitle: 'Pendientes del hogar y de los niños',
    Icon: CheckSquare,
  },
  {
    id: 'diario',
    title: 'Diario',
    subtitle: 'Logros y momentos especiales',
    Icon: BookHeart,
  },
  {
    id: 'reportes',
    title: 'Reportes',
    subtitle: 'Resumen mensual de gastos y custodia',
    Icon: BarChart3,
  },
];

export function MoreMenuSheet({
  open,
  activeScreen,
  themePreference,
  resolvedTheme,
  onClose,
  onSelect,
  onOpenSettings,
}: MoreMenuSheetProps) {
  const reduced = usePrefersReducedMotion();
  const isDark = resolvedTheme === 'dark';
  const isAuto = themePreference === 'auto';

  useEffect(() => {
    if (!open) return;
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        e.preventDefault();
        onClose();
      }
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [open, onClose]);

  return (
    <DraggableBottomSheet
      open={open}
      onClose={onClose}
      ariaLabel="Más secciones de CoParenting MX"
    >
      <div className="flex items-start justify-between gap-2 mb-4">
        <div className="min-w-0 space-y-1.5">
          <BrandLogo
            variant="lockup"
            size={22}
            textClassName="type-label font-display font-bold text-[#1E3A8A] dark:text-[#93C5FD]"
          />
          <div>
            <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">
              Secciones familiares
            </h2>
            <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
              Todo lo de Sofía y Mateo en un mismo lugar
            </p>
          </div>
        </div>
        <button
          type="button"
          onClick={onClose}
          aria-label="Cerrar menú"
          className="min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 press-spring cursor-pointer shrink-0"
        >
          <X className="w-5 h-5" />
        </button>
      </div>

      <div className="space-y-2">
        {SECTIONS.map((item, idx) => {
          const active = activeScreen === item.id;
          const SectionIcon = item.Icon;
          const isTopTier = idx < 3;
          return (
            <motion.button
              key={item.id}
              type="button"
              initial={
                reduced
                  ? false
                  : isTopTier
                    ? { opacity: 0, y: 12, scale: 0.985 }
                    : { opacity: 0, y: 10 }
              }
              animate={
                isTopTier ? { opacity: 1, y: 0, scale: 1 } : { opacity: 1, y: 0 }
              }
              transition={
                reduced
                  ? { duration: 0 }
                  : isTopTier
                    ? { ...SPRING_HERO, delay: 0.02 + idx * 0.04 }
                    : {
                        duration: 0.24,
                        delay: 0.14 + (idx - 3) * 0.045,
                        ease: EASE_EMPHATIC,
                      }
              }
              onClick={() => {
                onSelect(item.id);
                onClose();
              }}
              className={`w-full min-h-[64px] p-4 rounded-2xl flex items-center justify-between gap-4 text-left cursor-pointer border ${
                active
                  ? 'bg-[#1E3A8A] dark:bg-[#1D4ED8] text-white border-[#1E3A8A] dark:border-[#1D4ED8] shadow-sm active:shadow-none press-spring'
                  : 'ui-card-interactive text-[#1F2933] dark:text-[#F4F1EA]'
              }`}
            >
              <div className="flex items-center gap-4 min-w-0">
                <div
                  className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
                    active ? 'bg-white/16 text-white' : 'ui-icon-neutral'
                  }`}
                >
                  <SectionIcon className="w-5 h-5" />
                </div>
                <div className="min-w-0">
                  <div className="type-card leading-snug">{item.title}</div>
                  <div
                    className={`type-body-sm mt-1 ${
                      active ? 'text-white/90' : 'text-[#465363] dark:text-[#B8C9DF]'
                    }`}
                  >
                    {item.subtitle}
                  </div>
                </div>
              </div>
              <ChevronRight
                className={`w-5 h-5 shrink-0 ${
                  active ? 'text-white/90' : 'text-[#4E5B6B] dark:text-[#9DB3CE]'
                }`}
              />
            </motion.button>
          );
        })}
      </div>

      {/* Divider + Ajustes entry */}
      <motion.div
        initial={reduced ? false : { opacity: 0, y: 8 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{
          duration: reduced ? 0 : 0.24,
          delay: reduced ? 0 : 0.26,
          ease: EASE_OUT_SOFT,
        }}
        className="mt-4 pt-4 border-t border-[#1E3A8A]/10 dark:border-[#93C5FD]/16"
      >
        <button
          type="button"
          onClick={() => {
            onClose();
            onOpenSettings();
          }}
          className="w-full min-h-[64px] ui-card-interactive text-[#1F2933] dark:text-[#F4F1EA] flex items-center justify-between gap-4 text-left cursor-pointer"
        >
          <div className="flex items-center gap-4 min-w-0">
            <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
              <Settings className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <div className="type-card">Ajustes</div>
              <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                Tema automático, claro u oscuro cálido
              </div>
            </div>
          </div>
          <span className="inline-flex items-center gap-1 px-2 py-1 rounded-lg ui-surface-muted type-label text-[#1E3A8A] dark:text-[#93C5FD] shrink-0">
            {isAuto ? (
              <Monitor className="w-3.5 h-3.5" />
            ) : isDark ? (
              <Moon className="w-3.5 h-3.5" />
            ) : (
              <Sun className="w-3.5 h-3.5" />
            )}
            <span>{isAuto ? 'Auto' : isDark ? 'Oscuro' : 'Claro'}</span>
          </span>
        </button>
      </motion.div>
    </DraggableBottomSheet>
  );
}
