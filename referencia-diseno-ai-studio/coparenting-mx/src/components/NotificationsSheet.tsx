import { Bell, CalendarClock, Check, CheckCheck, GraduationCap, Wallet, X } from 'lucide-react';
import { motion } from 'motion/react';
import { useEffect } from 'react';
import {
  AnimatedCount,
  DraggableBottomSheet,
  EASE_EMPHATIC,
  EASE_OUT_SOFT,
  SPRING_HERO,
  SPRING_TACTILE,
  usePrefersReducedMotion,
} from './MotionPrimitives';

export interface NotificationItem {
  id: string;
  kind: 'exchange' | 'expense' | 'school';
  title: string;
  detail: string;
  timeLabel: string;
  read: boolean;
}

export const INITIAL_NOTIFICATIONS: NotificationItem[] = [
  {
    id: 'notif-exchange',
    kind: 'exchange',
    title: 'Recordatorio del intercambio del lunes',
    detail: 'Lunes 23 de noviembre · 6:00 p.m., Puerta Norte',
    timeLabel: 'Hoy · 10:30 a.m.',
    read: false,
  },
  {
    id: 'notif-balance',
    kind: 'expense',
    title: 'Saldo pendiente de $1,850 MXN por liquidar',
    detail: 'Gastos compartidos 50/50 de noviembre',
    timeLabel: 'Hoy · 10:28 a.m.',
    read: false,
  },
  {
    id: 'notif-school',
    kind: 'school',
    title: 'Aviso de la escuela',
    detail: 'Junta informativa del 2.º trimestre · Primaria Benito Juárez',
    timeLabel: 'Ayer · 4:15 p.m.',
    read: false,
  },
];

interface NotificationsSheetProps {
  open: boolean;
  notifications: NotificationItem[];
  onMarkAsRead: (id: string) => void;
  onMarkAllAsRead: () => void;
  onClose: () => void;
}

export function NotificationsSheet({
  open,
  notifications,
  onMarkAsRead,
  onMarkAllAsRead,
  onClose,
}: NotificationsSheetProps) {
  const reduced = usePrefersReducedMotion();
  const unreadCount = notifications.filter((n) => !n.read).length;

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

  const renderIcon = (kind: NotificationItem['kind'], read: boolean) => {
    const base =
      'w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0 transition-opacity';
    const dim = read ? 'opacity-65' : '';
    if (kind === 'exchange') {
      return (
        <div className={`${base} ${dim}`}>
          <CalendarClock className="w-5 h-5" />
        </div>
      );
    }
    if (kind === 'expense') {
      return (
        <div className={`${base} ${dim}`}>
          <Wallet className="w-5 h-5" />
        </div>
      );
    }
    return (
      <div className={`${base} ${dim}`}>
        <GraduationCap className="w-5 h-5" />
      </div>
    );
  };

  return (
    <DraggableBottomSheet
      open={open}
      onClose={onClose}
      ariaLabel="Centro de notificaciones"
    >
      <div className="space-y-4">
        {/* Header */}
        <div className="flex items-center justify-between gap-2">
          <div className="flex items-center gap-4 min-w-0">
            <div className="w-10 h-10 rounded-xl ui-icon-neutral flex items-center justify-center shrink-0">
              <Bell className="w-5 h-5" />
            </div>
            <div className="min-w-0">
              <h2 className="type-section text-[#1E3A8A] dark:text-[#93C5FD]">Notificaciones</h2>
              <p className="type-body-sm text-[#465363] dark:text-[#B8C9DF] tabular-nums">
                {unreadCount > 0 ? (
                  <>
                    <AnimatedCount value={unreadCount} durationMs={320} />{' '}
                    {unreadCount === 1 ? 'aviso sin leer' : 'avisos sin leer'}
                  </>
                ) : (
                  'Todos los avisos están leídos'
                )}
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label="Cerrar notificaciones"
            className="min-w-[48px] min-h-[48px] rounded-full flex items-center justify-center text-[#465363] dark:text-[#B8C9DF] hover:bg-[#1E3A8A]/8 dark:hover:bg-white/10 press-spring cursor-pointer shrink-0"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Notification list */}
        <div className="space-y-2">
          {notifications.map((item, idx) => (
            <motion.button
              key={item.id}
              type="button"
              initial={
                reduced
                  ? false
                  : item.read
                    ? { opacity: 0, y: 8 }
                    : { opacity: 0, y: 12, scale: 0.985 }
              }
              animate={item.read ? { opacity: 1, y: 0 } : { opacity: 1, y: 0, scale: 1 }}
              transition={
                reduced
                  ? { duration: 0 }
                  : item.read
                    ? {
                        duration: 0.24,
                        delay: 0.04 + idx * 0.05,
                        ease: EASE_EMPHATIC,
                      }
                    : { ...SPRING_HERO, delay: 0.03 + idx * 0.05 }
              }
              onClick={() => onMarkAsRead(item.id)}
              aria-label={`${item.title}. ${item.read ? 'Leída' : 'Sin leer, toca para marcar como leída'}`}
              className={`w-full min-h-[72px] p-4 rounded-2xl border text-left flex items-start gap-4 cursor-pointer ${
                item.read
                  ? 'bg-[#F7F1E8]/80 dark:bg-[#0F1B30] border-[#1E3A8A]/8 dark:border-[#93C5FD]/12 press-spring'
                  : 'ui-card-interactive'
              }`}
            >
              {renderIcon(item.kind, item.read)}

              <div className="flex-1 min-w-0 space-y-1">
                <div className="flex items-start justify-between gap-2">
                  <span
                    className={`type-card leading-snug ${
                      item.read
                        ? 'text-[#465363] dark:text-[#9DB3CE]'
                        : 'text-[#1F2933] dark:text-[#F4F1EA]'
                    }`}
                  >
                    {item.title}
                  </span>
                  {!item.read ? (
                    <motion.span
                      key={`${item.id}-unread`}
                      initial={reduced ? false : { scale: 0.72, opacity: 0 }}
                      animate={{ scale: 1, opacity: 1 }}
                      transition={reduced ? { duration: 0 } : SPRING_TACTILE}
                      aria-hidden="true"
                      className="mt-2 w-2.5 h-2.5 rounded-full bg-[#D97706] dark:bg-[#F59E0B] shrink-0"
                    />
                  ) : (
                    <motion.span
                      key={`${item.id}-read`}
                      initial={reduced ? false : { scale: 0.76, opacity: 0 }}
                      animate={{ scale: 1, opacity: 1 }}
                      transition={reduced ? { duration: 0 } : SPRING_TACTILE}
                      className="mt-1 inline-flex items-center gap-1 type-label text-[#1E3A8A] dark:text-[#93C5FD] shrink-0"
                    >
                      <Check className="w-3.5 h-3.5" />
                      <span>Leída</span>
                    </motion.span>
                  )}
                </div>

                <p
                  className={`type-body-sm ${
                    item.read
                      ? 'text-[#4E5B6B] dark:text-[#9DB3CE]'
                      : 'text-[#374151] dark:text-[#D5DFEC]'
                  }`}
                >
                  {item.detail}
                </p>

                <div className="type-label text-[#4E5B6B] dark:text-[#9DB3CE]">
                  {item.timeLabel}
                </div>
              </div>
            </motion.button>
          ))}
        </div>

        {/* Footer actions */}
        <motion.div
          initial={reduced ? false : { opacity: 0, y: 8 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{
            duration: reduced ? 0 : 0.24,
            delay: reduced ? 0 : 0.18,
            ease: EASE_OUT_SOFT,
          }}
          className="flex flex-col gap-2 pt-2"
        >
          <button
            type="button"
            onClick={onMarkAllAsRead}
            disabled={unreadCount === 0}
            className="w-full min-h-[48px] px-4 rounded-2xl ui-glass-btn-secondary disabled:opacity-50 press-spring font-display font-bold type-body-sm flex items-center justify-center gap-2 cursor-pointer"
          >
            <CheckCheck className="w-4 h-4 shrink-0" />
            <span>Marcar todas como leídas</span>
          </button>

          <button
            type="button"
            onClick={onClose}
            className="w-full min-h-[48px] px-4 rounded-2xl ui-glass-btn-primary press-spring font-display font-bold type-body cursor-pointer"
          >
            Cerrar
          </button>
        </motion.div>
      </div>
    </DraggableBottomSheet>
  );
}
