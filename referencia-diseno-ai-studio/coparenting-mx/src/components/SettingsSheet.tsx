import {
  BookOpen,
  Lightbulb,
  Monitor,
  Moon,
  Settings,
  Sparkles,
  Sun,
  Type,
  X,
} from 'lucide-react';
import { motion } from 'motion/react';
import { useEffect } from 'react';
import { BrandLogo } from './BrandLogo';
import {
  DraggableBottomSheet,
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  SPRING_HERO,
  SPRING_TACTILE,
  usePrefersReducedMotion,
} from './MotionPrimitives';

export type AppTheme = 'light' | 'dark';
export type ThemePreference = 'auto' | AppTheme;
export type AppTextSize = 'normal' | 'large';

interface SettingsSheetProps {
  open: boolean;
  themePreference: ThemePreference;
  resolvedTheme: AppTheme;
  textSize: AppTextSize;
  onChangePreference: (next: ThemePreference) => void;
  onChangeTextSize: (next: AppTextSize) => void;
  onReplayWelcome: () => void;
  onShowFabHintAgain: () => void;
  onClose: () => void;
}

export function SettingsSheet({
  open,
  themePreference,
  resolvedTheme,
  textSize,
  onChangePreference,
  onChangeTextSize,
  onReplayWelcome,
  onShowFabHintAgain,
  onClose,
}: SettingsSheetProps) {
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

  const handleToggleSwitch = () => {
    onChangePreference(isDark ? 'light' : 'dark');
  };

  return (
    <DraggableBottomSheet
      open={open}
      onClose={onClose}
      ariaLabel="Ajustes de CoParenting MX"
    >
      <div className="space-y-4">
        <div className="flex items-start justify-between gap-2">
          <div className="min-w-0 space-y-2">
            <BrandLogo
              variant="lockup"
              size={22}
              textClassName="type-label font-display font-bold text-[#1E3A8A] dark:text-[#93C5FD]"
            />
            <div className="flex items-center gap-4 min-w-0">
              <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                <Settings className="w-5 h-5" />
              </div>
              <div className="min-w-0">
                <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">Ajustes</h2>
                <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF]">
                  Apariencia y comodidad visual
                </p>
              </div>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar ajustes"
            className="min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 press-spring cursor-pointer shrink-0"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Warm Light / Dark / Auto Mode Card */}
        <motion.div
          initial={reduced ? false : { opacity: 0, y: 12, scale: 0.985 }}
          animate={{ opacity: 1, y: 0, scale: 1 }}
          transition={reduced ? { duration: 0 } : { ...SPRING_HERO, delay: 0.02 }}
          className="ui-card space-y-4"
        >
          <div className="flex items-center justify-between gap-4">
            <div className="flex items-center gap-4 min-w-0">
              <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                {isDark ? <Moon className="w-5 h-5" /> : <Sun className="w-5 h-5" />}
              </div>
              <div className="min-w-0">
                <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                  Modo oscuro cálido
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                  {isAuto
                    ? `Automático · siguiendo al sistema (${isDark ? 'oscuro' : 'claro'})`
                    : isDark
                      ? 'Manual · Azul marino de alto contraste'
                      : 'Manual · Crema cálido'}
                </div>
              </div>
            </div>

            {/* High-visibility accessible Switch with spring knob */}
            <button
              type="button"
              role="switch"
              aria-checked={isDark}
              aria-label="Alternar entre modo claro y modo oscuro cálido"
              onClick={handleToggleSwitch}
              className="min-w-[60px] min-h-[48px] flex items-center justify-center cursor-pointer rounded-full press-spring shrink-0"
            >
              <span
                className={`relative inline-flex items-center w-14 h-8 rounded-full p-1 transition-colors duration-200 ${
                  isDark ? 'bg-[#1D4ED8]' : 'bg-[#D9E4F2] dark:bg-[#28487A]'
                }`}
              >
                <motion.span
                  layout={!reduced}
                  transition={reduced ? { duration: 0 } : SPRING_TACTILE}
                  className={`w-6 h-6 rounded-full bg-white shadow-sm flex items-center justify-center ${
                    isDark ? 'ml-auto' : 'mr-auto'
                  }`}
                >
                  {isDark ? (
                    <Moon className="w-3.5 h-3.5 text-[#1E3A8A]" />
                  ) : (
                    <Sun className="w-3.5 h-3.5 text-[#92400E]" />
                  )}
                </motion.span>
              </span>
            </button>
          </div>

          {/* 3 clear mode choices (Claro / Oscuro / Automático) */}
          <div className="space-y-2">
            <div className="grid grid-cols-2 gap-2">
              <button
                type="button"
                onClick={() => onChangePreference('light')}
                aria-pressed={themePreference === 'light'}
                className={`min-h-[48px] px-3 py-2 rounded-xl type-body-sm font-semibold border flex items-center justify-center gap-2 press-spring cursor-pointer ${
                  themePreference === 'light'
                    ? 'ui-glass-btn-primary active:shadow-none'
                    : 'ui-surface-muted text-[#1F2933] dark:text-[#E6ECF5] hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35'
                }`}
              >
                <Sun className="w-4 h-4 shrink-0" />
                <span>Claro crema</span>
              </button>
              <button
                type="button"
                onClick={() => onChangePreference('dark')}
                aria-pressed={themePreference === 'dark'}
                className={`min-h-[48px] px-3 py-2 rounded-xl type-body-sm font-semibold border flex items-center justify-center gap-2 press-spring cursor-pointer ${
                  themePreference === 'dark'
                    ? 'ui-glass-btn-primary active:shadow-none'
                    : 'ui-surface-muted text-[#1F2933] dark:text-[#E6ECF5] hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35'
                }`}
              >
                <Moon className="w-4 h-4 shrink-0" />
                <span>Oscuro azul</span>
              </button>
            </div>

            <button
              type="button"
              onClick={() => onChangePreference('auto')}
              aria-pressed={isAuto}
              className={`w-full min-h-[48px] px-4 py-2 rounded-xl type-body-sm font-semibold border flex items-center justify-center gap-2 press-spring cursor-pointer ${
                isAuto
                  ? 'ui-glass-btn-primary active:shadow-none'
                  : 'ui-surface-muted text-[#1F2933] dark:text-[#E6ECF5] hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35'
              }`}
            >
              <Monitor className="w-4 h-4 shrink-0" />
              <span>Automático (seguir al sistema)</span>
            </button>
          </div>

          <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF]">
            Sin preferencia guardada, el tema sigue automáticamente al sistema en vivo (claro crema
            u oscuro azul). Si eliges Claro u Oscuro, tu preferencia se guarda en este dispositivo
            sin modificar los datos de ejemplo.
          </p>
        </motion.div>

        {/* Text Size Card: Normal / Grande */}
        <motion.div
          initial={reduced ? false : { opacity: 0, y: 12 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{
            duration: reduced ? 0 : 0.26,
            delay: reduced ? 0 : 0.07,
            ease: EASE_EMPHATIC,
          }}
          className="ui-card space-y-4"
        >
          <div className="flex items-center gap-4">
            <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
              <Type className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">Tamaño de texto</div>
              <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                {textSize === 'large'
                  ? 'Texto ampliado activo en toda la app'
                  : 'Tamaño estándar predeterminado'}
              </div>
            </div>
          </div>

          <div className="grid grid-cols-2 gap-2" role="group" aria-label="Tamaño de texto">
            <button
              type="button"
              onClick={() => onChangeTextSize('normal')}
              aria-pressed={textSize === 'normal'}
              className={`min-h-[48px] px-3 py-2 rounded-xl type-body-sm font-semibold border flex items-center justify-center gap-2 press-spring cursor-pointer ${
                textSize === 'normal'
                  ? 'ui-glass-btn-primary active:shadow-none'
                  : 'ui-surface-muted text-[#1F2933] dark:text-[#E6ECF5] hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35'
              }`}
            >
              <span className="type-label font-bold">Aa</span>
              <span>Normal</span>
            </button>
            <button
              type="button"
              onClick={() => onChangeTextSize('large')}
              aria-pressed={textSize === 'large'}
              className={`min-h-[48px] px-3 py-2 rounded-xl type-body-sm font-semibold border flex items-center justify-center gap-2 press-spring cursor-pointer ${
                textSize === 'large'
                  ? 'ui-glass-btn-primary active:shadow-none'
                  : 'ui-surface-muted text-[#1F2933] dark:text-[#E6ECF5] hover:border-[#1E3A8A]/30 dark:hover:border-[#93C5FD]/35'
              }`}
            >
              <span className="type-body font-bold leading-none">Aa</span>
              <span>Grande</span>
            </button>
          </div>
        </motion.div>

        {/* Reduced motion status info */}
        <motion.div
          initial={reduced ? false : { opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{
            duration: reduced ? 0 : 0.24,
            delay: reduced ? 0 : 0.12,
            ease: EASE_OUT_SOFT,
          }}
          className="ui-surface-muted p-4 flex items-center gap-4"
        >
          <Sparkles className="w-5 h-5 text-[#1E3A8A] dark:text-[#93C5FD] shrink-0" />
          <div className="type-body-sm text-[#374151] dark:text-[#D5DFEC]">
            <span className="font-semibold text-[#1E3A8A] dark:text-[#93C5FD]">
              Movimiento y accesibilidad:
            </span>{' '}
            {reduced
              ? 'Reducir movimiento activo en tu dispositivo (transiciones instantáneas).'
              : 'Animaciones suaves activas · respeta automáticamente los ajustes de tu sistema.'}
          </div>
        </motion.div>

        {/* Guide & Onboarding actions: Ver introducción + Mostrar pista de nuevo */}
        <motion.div
          initial={reduced ? false : { opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{
            duration: reduced ? 0 : 0.24,
            delay: reduced ? 0 : 0.17,
            ease: EASE_OUT_SOFT,
          }}
          className="space-y-2"
        >
          <button
            type="button"
            onClick={() => {
              onClose();
              onReplayWelcome();
            }}
            className="w-full min-h-[64px] ui-card-interactive flex items-center justify-between gap-4 text-left cursor-pointer"
          >
            <div className="flex items-center gap-4 min-w-0">
              <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                <BookOpen className="w-5 h-5" />
              </div>
              <div className="min-w-0">
                <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                  Ver introducción
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                  Recorrido rápido de 3 pasos por la app
                </div>
              </div>
            </div>
            <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD] shrink-0">Abrir</span>
          </button>

          <button
            type="button"
            onClick={() => {
              onClose();
              onShowFabHintAgain();
            }}
            className="w-full min-h-[64px] ui-card-interactive flex items-center justify-between gap-4 text-left cursor-pointer"
          >
            <div className="flex items-center gap-4 min-w-0">
              <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
                <Lightbulb className="w-5 h-5" />
              </div>
              <div className="min-w-0">
                <div className="type-card text-[#1F2933] dark:text-[#F4F1EA]">
                  Mostrar pista de nuevo
                </div>
                <div className="type-body-sm text-[#465363] dark:text-[#B8C9DF] mt-1">
                  Vuelve a mostrar el aviso sobre el botón «+»
                </div>
              </div>
            </div>
            <span className="type-label text-[#1E3A8A] dark:text-[#93C5FD] shrink-0">Ver</span>
          </button>
        </motion.div>

        <button
          type="button"
          onClick={onClose}
          className="w-full min-h-[48px] rounded-2xl ui-glass-btn-primary active:shadow-none press-spring font-display font-bold type-body cursor-pointer"
        >
          Listo
        </button>
      </div>
    </DraggableBottomSheet>
  );
}
