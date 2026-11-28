import { CheckCircle2, ChevronLeft, Undo2 } from 'lucide-react';
import { AnimatePresence, LayoutGroup, MotionConfig, motion } from 'motion/react';
import { useEffect, useRef, useState, type TouchEvent } from 'react';
import { AddExpenseSheet } from './components/AddExpenseSheet';
import { BottomNav } from './components/BottomNav';
import { EmergencyKitSheet } from './components/EmergencyKitSheet';
import { MoreMenuSheet } from './components/MoreMenuSheet';
import {
  AnimatedScreen,
  MOTION_TOKENS,
  REDUCED_FADE_TRANSITION,
  SPRING_FAST,
  usePrefersReducedMotion,
} from './components/MotionPrimitives';
import {
  INITIAL_NOTIFICATIONS,
  NotificationsSheet,
  type NotificationItem,
} from './components/NotificationsSheet';
import {
  SettingsSheet,
  type AppTextSize,
  type AppTheme,
  type ThemePreference,
} from './components/SettingsSheet';
import { SettleModal } from './components/SettleModal';
import { WelcomeOnboarding } from './components/WelcomeOnboarding';
import {
  WhatsAppShareSheet,
  type WhatsAppSummaryMode,
} from './components/WhatsAppShareSheet';
import {
  AI_SUGGESTED_PROMPTS,
  INITIAL_AGENDA,
  INITIAL_AI_MESSAGES,
  INITIAL_DIARY_ENTRIES,
  INITIAL_EXCHANGE_CHECKLIST,
  INITIAL_EXPENSES,
  INITIAL_MESSAGES,
  INITIAL_SCHOOL_RECORDS,
  INITIAL_TASKS,
  computeBalance,
  formatMxn,
} from './data/mockData';
import { AiAssistantScreen } from './screens/AiAssistantScreen';
import { CalendarScreen } from './screens/CalendarScreen';
import { DiaryScreen } from './screens/DiaryScreen';
import { DocumentsScreen } from './screens/DocumentsScreen';
import { ExpensesScreen } from './screens/ExpensesScreen';
import { HealthScreen } from './screens/HealthScreen';
import { HomeScreen } from './screens/HomeScreen';
import { MessagesScreen } from './screens/MessagesScreen';
import { ReportsScreen } from './screens/ReportsScreen';
import { SchoolScreen } from './screens/SchoolScreen';
import { TasksScreen } from './screens/TasksScreen';
import type {
  AgendaItem,
  AiChatMessage,
  ChatMessage,
  ChecklistItem,
  ChildFilter,
  ChildId,
  ChildSchoolRecord,
  DiaryEntry,
  Expense,
  ScreenId,
  SettlementRecord,
  TaskItem,
} from './types';
import {
  installGlobalTouchSheen,
  triggerAndroidHaptic,
} from './utils/androidMobile';
import { computeAdjustedBalance } from './utils/financialHealth';
import {
  generateCarlosContextualReply,
  generateLocalCoparentingReply,
  pickDistinctFollowUps,
} from './utils/localAiHelper';

const THEME_STORAGE_KEY = 'coparenting-mx-theme';
const TEXT_SIZE_STORAGE_KEY = 'coparenting-mx-text-size';
const FAB_HINT_STORAGE_KEY = 'coparenting-mx-fab-hint-seen';
const WELCOME_STORAGE_KEY = 'coparenting-mx-welcome-seen';
const NOTIFICATIONS_READ_STORAGE_KEY = 'coparenting-mx-notifications-read';

const MAIN_SWIPE_SCREENS: ScreenId[] = ['inicio', 'calendario', 'gastos', 'mensajes'];
const SECONDARY_SCREENS: ScreenId[] = [
  'ia',
  'salud',
  'escuela',
  'documentos',
  'tareas',
  'diario',
  'reportes',
];

function readSavedThemePreference(): ThemePreference {
  if (typeof window === 'undefined') return 'auto';
  try {
    const saved = window.localStorage.getItem(THEME_STORAGE_KEY);
    if (saved === 'dark' || saved === 'light') return saved;
    return 'auto';
  } catch {
    return 'auto';
  }
}

function getSystemTheme(): AppTheme {
  if (typeof window === 'undefined' || typeof window.matchMedia !== 'function') {
    return 'light';
  }
  return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
}

function readShouldShowFabHint(): boolean {
  if (typeof window === 'undefined') return false;
  try {
    return window.localStorage.getItem(FAB_HINT_STORAGE_KEY) !== '1';
  } catch {
    return false;
  }
}

function readSavedTextSize(): AppTextSize {
  if (typeof window === 'undefined') return 'normal';
  try {
    return window.localStorage.getItem(TEXT_SIZE_STORAGE_KEY) === 'large' ? 'large' : 'normal';
  } catch {
    return 'normal';
  }
}

function readShouldShowWelcome(): boolean {
  if (typeof window === 'undefined') return false;
  try {
    return window.localStorage.getItem(WELCOME_STORAGE_KEY) !== '1';
  } catch {
    return false;
  }
}

function readInitialNotifications(): NotificationItem[] {
  if (typeof window === 'undefined') return INITIAL_NOTIFICATIONS;
  try {
    const raw = window.localStorage.getItem(NOTIFICATIONS_READ_STORAGE_KEY);
    if (!raw) return INITIAL_NOTIFICATIONS;
    const parsed: unknown = JSON.parse(raw);
    if (!Array.isArray(parsed)) return INITIAL_NOTIFICATIONS;
    const readIds = new Set(parsed.filter((id): id is string => typeof id === 'string'));
    return INITIAL_NOTIFICATIONS.map((item) => ({
      ...item,
      read: item.read || readIds.has(item.id),
    }));
  } catch {
    return INITIAL_NOTIFICATIONS;
  }
}

function isSwipeBlockedTarget(target: EventTarget | null): boolean {
  if (!(target instanceof Element)) return false;
  if (target.closest('input, textarea, select, [contenteditable="true"], [data-no-swipe="true"]')) {
    return true;
  }
  let el: Element | null = target;
  while (el && el !== document.body) {
    if (el instanceof HTMLElement && el.scrollWidth > el.clientWidth + 4) {
      const overflowX = window.getComputedStyle(el).overflowX;
      if (overflowX === 'auto' || overflowX === 'scroll') {
        return true;
      }
    }
    el = el.parentElement;
  }
  return false;
}

export default function App() {
  const reduced = usePrefersReducedMotion();
  const [themePreference, setThemePreference] = useState<ThemePreference>(
    readSavedThemePreference
  );
  const [systemTheme, setSystemTheme] = useState<AppTheme>(getSystemTheme);
  const resolvedTheme: AppTheme = themePreference === 'auto' ? systemTheme : themePreference;
  const [textSize, setTextSize] = useState<AppTextSize>(readSavedTextSize);

  const [activeScreen, setActiveScreen] = useState<ScreenId>('inicio');
  const [calendarInitialDay, setCalendarInitialDay] = useState<number | undefined>(undefined);
  const [calendarProposalTrigger, setCalendarProposalTrigger] = useState<number>(0);
  const [tasksFocusTrigger, setTasksFocusTrigger] = useState<number>(0);
  const [diaryAddTrigger, setDiaryAddTrigger] = useState<number>(0);
  const [navDirection, setNavDirection] = useState<number>(0);
  const [swipeOffsetX, setSwipeOffsetX] = useState<number>(0);
  const [isEdgeBackDragging, setIsEdgeBackDragging] = useState<boolean>(false);
  const [childFilter, setChildFilter] = useState<ChildFilter>('todos');
  const [showAddExpense, setShowAddExpense] = useState(false);
  const [showSettleModal, setShowSettleModal] = useState(false);
  const [settleModalMode, setSettleModalMode] = useState<'total' | 'parcial'>('total');
  const [showMoreMenu, setShowMoreMenu] = useState(false);
  const [showSettings, setShowSettings] = useState(false);
  const [showNotifications, setShowNotifications] = useState(false);
  const [showEmergencyKit, setShowEmergencyKit] = useState(false);
  const [whatsAppShareMode, setWhatsAppShareMode] = useState<WhatsAppSummaryMode | null>(null);
  const [handoffConfirmedAt, setHandoffConfirmedAt] = useState<string | null>(null);
  const [showWelcome, setShowWelcome] = useState<boolean>(readShouldShowWelcome);
  const [showFabHint, setShowFabHint] = useState<boolean>(readShouldShowFabHint);
  const [toast, setToast] = useState<{
    id: number;
    message: string;
    undoLabel?: string;
    onUndo?: () => void;
  } | null>(null);
  const [notifications, setNotifications] = useState<NotificationItem[]>(readInitialNotifications);

  // Local interactive prototype state
  const [checklist, setChecklist] = useState<ChecklistItem[]>(INITIAL_EXCHANGE_CHECKLIST);
  const [agenda, setAgenda] = useState<AgendaItem[]>(INITIAL_AGENDA);
  const [expenses, setExpenses] = useState<Expense[]>(INITIAL_EXPENSES);
  const [partialPaidMxn, setPartialPaidMxn] = useState<number>(0);
  const [settlements, setSettlements] = useState<SettlementRecord[]>([]);
  const [messages, setMessages] = useState<ChatMessage[]>(INITIAL_MESSAGES);
  const [unreadMessages, setUnreadMessages] = useState<number>(1);
  const [isCarlosTyping, setIsCarlosTyping] = useState(false);
  const [aiDraftForChat, setAiDraftForChat] = useState<string | undefined>(undefined);
  const [aiMessages, setAiMessages] = useState<AiChatMessage[]>(INITIAL_AI_MESSAGES);
  const [aiSuggestedPrompts, setAiSuggestedPrompts] = useState<string[]>(AI_SUGGESTED_PROMPTS);
  const [isAiTyping, setIsAiTyping] = useState(false);
  const [streamingAiId, setStreamingAiId] = useState<string | null>(null);
  const [schoolRecords, setSchoolRecords] =
    useState<Record<ChildId, ChildSchoolRecord>>(INITIAL_SCHOOL_RECORDS);
  const [tasks, setTasks] = useState<TaskItem[]>(INITIAL_TASKS);
  const [diaryEntries, setDiaryEntries] = useState<DiaryEntry[]>(INITIAL_DIARY_ENTRIES);

  const aiTimerRef = useRef<number | null>(null);
  const aiStreamTimeoutRef = useRef<number | null>(null);
  const aiSuggestedPromptsRef = useRef<string[]>(AI_SUGGESTED_PROMPTS);
  const chatTimerRef = useRef<number | null>(null);
  const toastTimerRef = useRef<number | null>(null);
  const ackCounterRef = useRef<number>(0);
  const fabButtonRef = useRef<HTMLButtonElement | null>(null);
  const swipeRef = useRef<{
    startX: number;
    startY: number;
    startTime: number;
    mode: 'tabs' | 'edge-back';
    cancelled: boolean;
  } | null>(null);

  // Follow OS prefers-color-scheme live
  useEffect(() => {
    if (typeof window === 'undefined' || typeof window.matchMedia !== 'function') return;
    const mql = window.matchMedia('(prefers-color-scheme: dark)');
    const syncSystem = (matches: boolean) => setSystemTheme(matches ? 'dark' : 'light');
    syncSystem(mql.matches);
    const onChange = (e: MediaQueryListEvent) => syncSystem(e.matches);

    if (typeof mql.addEventListener === 'function') {
      mql.addEventListener('change', onChange);
      return () => mql.removeEventListener('change', onChange);
    }
    mql.addListener(onChange);
    return () => mql.removeListener(onChange);
  }, []);

  // Sync resolved theme to <html>
  useEffect(() => {
    document.documentElement.setAttribute('data-theme', resolvedTheme);
  }, [resolvedTheme]);

  // Optical Touch Sheen specular reflection on Liquid Glass cards for Android touch
  useEffect(() => installGlobalTouchSheen(), []);

  // Persist manual preference or clear storage when set to auto
  useEffect(() => {
    try {
      if (themePreference === 'auto') {
        window.localStorage.removeItem(THEME_STORAGE_KEY);
      } else {
        window.localStorage.setItem(THEME_STORAGE_KEY, themePreference);
      }
    } catch {
      // Ignore storage restrictions
    }
  }, [themePreference]);

  // Sync text size to <html> and persist in localStorage
  useEffect(() => {
    document.documentElement.setAttribute('data-text-size', textSize);
    try {
      window.localStorage.setItem(TEXT_SIZE_STORAGE_KEY, textSize);
    } catch {
      // Ignore storage restrictions
    }
  }, [textSize]);

  // Persist read notification IDs in localStorage
  useEffect(() => {
    try {
      const readIds = notifications.filter((n) => n.read).map((n) => n.id);
      window.localStorage.setItem(NOTIFICATIONS_READ_STORAGE_KEY, JSON.stringify(readIds));
    } catch {
      // Ignore storage restrictions
    }
  }, [notifications]);

  useEffect(() => {
    aiSuggestedPromptsRef.current = aiSuggestedPrompts;
  }, [aiSuggestedPrompts]);

  useEffect(() => {
    return () => {
      if (aiTimerRef.current) window.clearTimeout(aiTimerRef.current);
      if (aiStreamTimeoutRef.current) window.clearTimeout(aiStreamTimeoutRef.current);
      if (chatTimerRef.current) window.clearTimeout(chatTimerRef.current);
      if (toastTimerRef.current) window.clearTimeout(toastTimerRef.current);
    };
  }, []);

  const triggerToast = (
    message: string,
    options?: { undoLabel?: string; onUndo?: () => void; durationMs?: number }
  ) => {
    const toastId = Date.now();
    setToast({
      id: toastId,
      message,
      undoLabel: options?.undoLabel,
      onUndo: options?.onUndo,
    });
    if (toastTimerRef.current) window.clearTimeout(toastTimerRef.current);
    const timeout = options?.durationMs ?? (options?.onUndo ? 5200 : 2800);
    toastTimerRef.current = window.setTimeout(() => {
      setToast((current) => (current?.id === toastId ? null : current));
    }, timeout);
  };

  const navigateTo = (screen: ScreenId, explicitDirection?: number) => {
    if (screen === activeScreen) return;
    let resolvedDirection = explicitDirection ?? 0;

    // Coherent directional continuity across both main tabs and secondary sections
    if (explicitDirection === undefined) {
      const fromMainIdx = MAIN_SWIPE_SCREENS.indexOf(activeScreen);
      const toMainIdx = MAIN_SWIPE_SCREENS.indexOf(screen);
      const fromSecIdx = SECONDARY_SCREENS.indexOf(activeScreen);
      const toSecIdx = SECONDARY_SCREENS.indexOf(screen);

      if (fromMainIdx !== -1 && toMainIdx !== -1) {
        resolvedDirection = toMainIdx > fromMainIdx ? 1 : -1;
      } else if (fromSecIdx === -1 && toSecIdx !== -1) {
        resolvedDirection = 1;
      } else if (fromSecIdx !== -1 && toSecIdx === -1) {
        resolvedDirection = -1;
      } else if (fromSecIdx !== -1 && toSecIdx !== -1) {
        resolvedDirection = toSecIdx > fromSecIdx ? 1 : -1;
      }
    }

    if (screen !== 'calendario') {
      setCalendarInitialDay(undefined);
      setCalendarProposalTrigger(0);
    }
    if (screen !== 'tareas') {
      setTasksFocusTrigger(0);
    }
    if (screen !== 'diario') {
      setDiaryAddTrigger(0);
    }

    setNavDirection(resolvedDirection);
    setActiveScreen(screen);
    if (screen === 'mensajes') {
      setUnreadMessages(0);
    }
    window.requestAnimationFrame(() => {
      window.scrollTo({ top: 0, behavior: 'auto' });
    });
  };

  const handleOpenNextExchangeInCalendar = () => {
    setCalendarProposalTrigger(0);
    setCalendarInitialDay(23);
    navigateTo('calendario', 1);
  };

  const handleQuickProposeCustody = () => {
    setCalendarInitialDay(23);
    setCalendarProposalTrigger((c) => c + 1);
    navigateTo('calendario', 1);
  };

  const handleQuickAddTask = () => {
    setTasksFocusTrigger((c) => c + 1);
    navigateTo('tareas', 1);
  };

  const handleQuickAddDiary = () => {
    setDiaryAddTrigger((c) => c + 1);
    navigateTo('diario', 1);
  };

  const handleQuickNewMessage = () => {
    navigateTo('mensajes', 1);
  };

  const handleBackToHome = () => {
    navigateTo('inicio', -1);
  };

  const dismissFabHint = () => {
    setShowFabHint(false);
    try {
      window.localStorage.setItem(FAB_HINT_STORAGE_KEY, '1');
    } catch {
      // Ignore storage restrictions
    }
  };

  const openAddExpense = () => {
    if (showFabHint) dismissFabHint();
    setShowAddExpense(true);
  };

  const toggleAddExpense = () => {
    if (showFabHint) dismissFabHint();
    setShowAddExpense((prev) => !prev);
  };

  const handleChangeThemePreference = (next: ThemePreference) => {
    setThemePreference(next);
    if (next === 'auto') {
      triggerToast(
        `Tema automático · siguiendo al sistema (${systemTheme === 'dark' ? 'oscuro' : 'claro'})`
      );
    } else if (next === 'dark') {
      triggerToast('Modo oscuro cálido activado');
    } else {
      triggerToast('Modo claro crema activado');
    }
  };

  const handleChangeTextSize = (next: AppTextSize) => {
    setTextSize(next);
    triggerToast(
      next === 'large' ? 'Tamaño de texto grande activado' : 'Tamaño de texto normal activado'
    );
  };

  const handleMarkNotificationRead = (id: string) => {
    setNotifications((prev) => prev.map((n) => (n.id === id ? { ...n, read: true } : n)));
  };

  const handleMarkAllNotificationsRead = () => {
    setNotifications((prev) => prev.map((n) => ({ ...n, read: true })));
    triggerToast('Todas las notificaciones marcadas como leídas');
  };

  const handleCompleteWelcome = () => {
    setShowWelcome(false);
    try {
      window.localStorage.setItem(WELCOME_STORAGE_KEY, '1');
    } catch {
      // Ignore storage restrictions
    }
  };

  const handleReplayWelcome = () => {
    setShowWelcome(true);
  };

  const handleShowFabHintAgain = () => {
    try {
      window.localStorage.removeItem(FAB_HINT_STORAGE_KEY);
    } catch {
      // Ignore storage restrictions
    }
    setShowFabHint(true);
  };

  const unreadNotificationsCount = notifications.filter((n) => !n.read).length;

  const handleTouchStart = (e: TouchEvent<HTMLElement>) => {
    if (
      showWelcome ||
      showNotifications ||
      showAddExpense ||
      showSettleModal ||
      showMoreMenu ||
      showSettings
    ) {
      swipeRef.current = null;
      return;
    }
    if (e.touches.length !== 1) {
      swipeRef.current = null;
      return;
    }
    if (isSwipeBlockedTarget(e.target)) {
      swipeRef.current = null;
      return;
    }

    const touch = e.touches[0];
    const shellRect = e.currentTarget.getBoundingClientRect();
    const localX = touch.clientX - shellRect.left;
    const isSecondary = SECONDARY_SCREENS.includes(activeScreen);

    if (isSecondary) {
      // Interruptible edge-swipe back from left edge on secondary screens
      if (localX <= 52) {
        swipeRef.current = {
          startX: touch.clientX,
          startY: touch.clientY,
          startTime: Date.now(),
          mode: 'edge-back',
          cancelled: false,
        };
      } else {
        swipeRef.current = null;
      }
      return;
    }

    if (!MAIN_SWIPE_SCREENS.includes(activeScreen)) {
      swipeRef.current = null;
      return;
    }

    swipeRef.current = {
      startX: touch.clientX,
      startY: touch.clientY,
      startTime: Date.now(),
      mode: 'tabs',
      cancelled: false,
    };
  };

  const handleTouchMove = (e: TouchEvent<HTMLElement>) => {
    const state = swipeRef.current;
    if (!state || state.cancelled) return;
    if (e.touches.length !== 1) {
      state.cancelled = true;
      setSwipeOffsetX(0);
      setIsEdgeBackDragging(false);
      return;
    }
    const touch = e.touches[0];
    const signedDx = touch.clientX - state.startX;
    const dx = Math.abs(signedDx);
    const dy = Math.abs(touch.clientY - state.startY);
    if ((dx > 10 || dy > 10) && dy > dx * 0.72) {
      state.cancelled = true;
      setSwipeOffsetX(0);
      setIsEdgeBackDragging(false);
      return;
    }

    if (state.mode === 'edge-back') {
      if (signedDx <= 0) {
        setSwipeOffsetX(0);
        setIsEdgeBackDragging(false);
        return;
      }
      if (!reduced && signedDx > 8) {
        setIsEdgeBackDragging(true);
        const clamped = Math.min(148, signedDx * 0.65);
        setSwipeOffsetX(clamped);
      }
      return;
    }

    if (!reduced && dx > 12) {
      const currentIdx = MAIN_SWIPE_SCREENS.indexOf(activeScreen);
      const hittingEdge =
        (signedDx > 0 && currentIdx <= 0) ||
        (signedDx < 0 && currentIdx >= MAIN_SWIPE_SCREENS.length - 1);
      const factor = hittingEdge ? 0.12 : 0.36;
      const clamped = Math.max(-52, Math.min(52, signedDx * factor));
      setSwipeOffsetX(clamped);
    }
  };

  const handleTouchEnd = (e: TouchEvent<HTMLElement>) => {
    const state = swipeRef.current;
    swipeRef.current = null;
    setSwipeOffsetX(0);
    setIsEdgeBackDragging(false);
    if (!state || state.cancelled) return;
    const touch = e.changedTouches[0];
    if (!touch) return;

    const dx = touch.clientX - state.startX;
    const dy = touch.clientY - state.startY;
    const elapsed = Math.max(1, Date.now() - state.startTime);
    const velocityX = Math.abs(dx) / elapsed; // px per ms

    if (state.mode === 'edge-back') {
      const completedBack = (dx > 86 || (dx > 42 && velocityX > 0.45)) && dx > Math.abs(dy) * 1.4;
      if (completedBack) {
        handleBackToHome();
      }
      return;
    }

    if (elapsed > 720 || Math.abs(dx) < 64 || Math.abs(dx) <= Math.abs(dy) * 1.5) {
      return;
    }

    const currentIdx = MAIN_SWIPE_SCREENS.indexOf(activeScreen);
    if (currentIdx === -1) return;

    if (dx < 0 && currentIdx < MAIN_SWIPE_SCREENS.length - 1) {
      navigateTo(MAIN_SWIPE_SCREENS[currentIdx + 1], 1);
    } else if (dx > 0 && currentIdx > 0) {
      navigateTo(MAIN_SWIPE_SCREENS[currentIdx - 1], -1);
    }
  };

  const handleToggleChecklist = (id: string) => {
    setChecklist((prev) =>
      prev.map((item) => (item.id === id ? { ...item, checked: !item.checked } : item))
    );
  };

  const handleToggleAgenda = (id: string) => {
    setAgenda((prev) =>
      prev.map((item) => (item.id === id ? { ...item, done: !item.done } : item))
    );
  };

  const handleAddExpense = (newExpense: Omit<Expense, 'id'>) => {
    const created: Expense = {
      ...newExpense,
      id: `exp-${Date.now()}`,
    };
    setExpenses((prev) => [created, ...prev]);
    triggerToast(
      `Gasto registrado: ${created.concept} (${formatMxn(created.amountMxn)})`,
      {
        undoLabel: 'Deshacer',
        onUndo: () => {
          setExpenses((prev) => prev.filter((item) => item.id !== created.id));
          triggerToast(`Registro deshecho: ${created.concept}`);
        },
      }
    );
  };

  const handleDeleteExpense = (id: string) => {
    const targetIndex = expenses.findIndex((item) => item.id === id);
    if (targetIndex === -1) return;
    const removed = expenses[targetIndex];

    setExpenses((prev) => prev.filter((item) => item.id !== id));
    triggerToast(
      `Gasto eliminado: ${removed.concept} (${formatMxn(removed.amountMxn)})`,
      {
        undoLabel: 'Deshacer',
        onUndo: () => {
          setExpenses((prev) => {
            if (prev.some((e) => e.id === removed.id)) return prev;
            const copy = [...prev];
            copy.splice(Math.min(targetIndex, copy.length), 0, removed);
            return copy;
          });
          triggerToast(`Gasto restaurado: ${removed.concept}`);
        },
      }
    );
  };

  const openSettleModal = (mode: 'total' | 'parcial' = 'total') => {
    setSettleModalMode(mode);
    setShowSettleModal(true);
  };

  const handleConfirmSettle = (method: string) => {
    const adjusted = computeAdjustedBalance(expenses, partialPaidMxn, 'todos');
    if (adjusted.pendingCount === 0) return;

    const record: SettlementRecord = {
      id: `settle-${Date.now()}`,
      dateLabel: '22 nov 2026',
      amountMxn: Math.abs(adjusted.netForMama),
      method,
      itemsCount: adjusted.pendingCount,
      isPartial: false,
      remainingMxn: 0,
      payerLabel: adjusted.netForMama >= 0 ? 'Carlos (Papá)' : 'Mariana (Mamá)',
      receiverLabel: adjusted.netForMama >= 0 ? 'Mariana (Mamá)' : 'Carlos (Papá)',
    };

    setExpenses((prev) =>
      prev.map((e) =>
        e.status === 'pendiente'
          ? { ...e, status: 'liquidado', confirmedAt: '22 nov 2026' }
          : e
      )
    );
    setPartialPaidMxn(0);
    setSettlements((prev) => [record, ...prev]);
    triggerToast(`Liquidación confirmada por ${formatMxn(record.amountMxn)}`);
  };

  const handleConfirmPartialSettle = (amountMxn: number, method: string) => {
    const adjusted = computeAdjustedBalance(expenses, partialPaidMxn, 'todos');
    if (adjusted.pendingCount === 0) return;

    const remainingBefore = Math.abs(adjusted.netForMama);
    const applied = Math.max(0, Math.min(remainingBefore - 1, Math.round(amountMxn)));
    if (applied <= 0) return;

    const nextPartial = partialPaidMxn + applied;
    const remainingAfter = Math.max(0, remainingBefore - applied);

    const record: SettlementRecord = {
      id: `settle-partial-${Date.now()}`,
      dateLabel: '22 nov 2026',
      amountMxn: applied,
      method,
      itemsCount: adjusted.pendingCount,
      isPartial: true,
      remainingMxn: remainingAfter,
      payerLabel: adjusted.netForMama >= 0 ? 'Carlos (Papá)' : 'Mariana (Mamá)',
      receiverLabel: adjusted.netForMama >= 0 ? 'Mariana (Mamá)' : 'Carlos (Papá)',
    };

    setPartialPaidMxn(nextPartial);
    setSettlements((prev) => [record, ...prev]);
    triggerToast(
      `Pago parcial de ${formatMxn(applied)} registrado · Resto: ${formatMxn(remainingAfter)}`
    );
  };

  const handleResetPartialPayment = () => {
    setPartialPaidMxn(0);
    setSettlements((prev) => prev.filter((s) => !s.isPartial));
    triggerToast('Saldo restaurado al estado pendiente');
  };

  const handleRejectExpense = (id: string, reason: string) => {
    setExpenses((prev) => {
      const next = prev.map((e) =>
        e.id === id ? { ...e, status: 'rechazado' as const, rejectionReason: reason } : e
      );
      const nextBal = computeBalance(next, 'todos');
      if (partialPaidMxn >= Math.abs(nextBal.netForMama)) {
        setPartialPaidMxn(0);
      }
      return next;
    });
    triggerToast('Gasto marcado en aclaración (excluido del saldo)', {
      undoLabel: 'Deshacer',
      onUndo: () => {
        setExpenses((prev) =>
          prev.map((e) =>
            e.id === id
              ? { ...e, status: 'pendiente' as const, rejectionReason: undefined }
              : e
          )
        );
        triggerToast('Aclaración deshecha · gasto devuelto a pendiente');
      },
    });
  };

  const handleApproveExpense = (id: string) => {
    const previous = expenses.find((e) => e.id === id);
    if (!previous || previous.status === 'liquidado') return;
    triggerAndroidHaptic('confirm');
    setExpenses((prev) =>
      prev.map((e) =>
        e.id === id
          ? {
              ...e,
              status: 'liquidado' as const,
              confirmedAt: 'Hoy · 22 nov',
              rejectionReason: undefined,
            }
          : e
      )
    );
    triggerToast(`Gasto aprobado: ${previous.concept}`, {
      undoLabel: 'Deshacer',
      onUndo: () => {
        setExpenses((prev) =>
          prev.map((e) => (e.id === id ? previous : e))
        );
        triggerToast(`Aprobación deshecha: ${previous.concept}`);
      },
    });
  };

  const handleRestoreExpense = (id: string) => {
    setExpenses((prev) =>
      prev.map((e) =>
        e.id === id ? { ...e, status: 'pendiente' as const, rejectionReason: undefined } : e
      )
    );
    triggerToast('Gasto corregido y devuelto a pendientes');
  };

  const handleSendPaymentReminder = (amountMxn: number) => {
    const draft = `Hola Carlos, cuando tengas un momento revisamos el saldo 50/50 pendiente de ${formatMxn(amountMxn)} en la app. Sin prisa, ¡gracias!`;
    setAiDraftForChat(draft);
    navigateTo('mensajes', 1);
    triggerToast('Recordatorio amable listo en Mensajes');
  };

  const handleSendCustodyReminder = (dayLabel: string) => {
    const draft = `Hola Carlos, solo te confirmo el horario acordado de ${dayLabel} con Sofía y Mateo en el calendario. Avísame cualquier ajuste, ¡gracias!`;
    setAiDraftForChat(draft);
    navigateTo('mensajes', 1);
    triggerToast('Recordatorio de entrega listo en Mensajes');
  };

  const handleConfirmHandoff = () => {
    const previous = handoffConfirmedAt;
    const nowTime = new Date().toLocaleTimeString('es-MX', {
      hour: '2-digit',
      minute: '2-digit',
      hour12: true,
    });
    triggerAndroidHaptic('confirm');
    setHandoffConfirmedAt(nowTime);
    triggerToast(`Entrega / recogida confirmada (${nowTime})`, {
      undoLabel: 'Deshacer',
      onUndo: () => {
        setHandoffConfirmedAt(previous);
        triggerToast('Registro de entrega deshecho');
      },
    });
  };

  const handleScreenRefresh = (sectionLabel: string) => {
    triggerAndroidHaptic('refresh');
    triggerToast(`${sectionLabel} al día`);
  };

  const handleAttachmentHint = () => {
    triggerToast('Adjuntos disponibles en la versión con almacenamiento conectado');
  };

  const handleSendMessage = (text: string) => {
    const now = new Date();
    const timeLabel = now.toLocaleTimeString('es-MX', {
      hour: 'numeric',
      minute: '2-digit',
      hour12: true,
    });
    const newMsg: ChatMessage = {
      id: `msg-${Date.now()}`,
      sender: 'mama',
      text,
      time: timeLabel,
      dateGroup: 'Hoy · Dom 22 nov',
    };
    setMessages((prev) => [...prev, newMsg]);

    if (chatTimerRef.current) window.clearTimeout(chatTimerRef.current);
    setIsCarlosTyping(true);
    chatTimerRef.current = window.setTimeout(() => {
      const replyText = generateCarlosContextualReply(text, ackCounterRef.current);
      ackCounterRef.current += 1;
      const replyTime = new Date().toLocaleTimeString('es-MX', {
        hour: 'numeric',
        minute: '2-digit',
        hour12: true,
      });
      setMessages((prev) => [
        ...prev,
        {
          id: `msg-p-${Date.now()}`,
          sender: 'papa',
          text: replyText,
          time: replyTime,
          dateGroup: 'Hoy · Dom 22 nov',
        },
      ]);
      setIsCarlosTyping(false);
    }, 1750);
  };

  const handleAskAi = (prompt: string) => {
    if (aiTimerRef.current) window.clearTimeout(aiTimerRef.current);
    if (aiStreamTimeoutRef.current) window.clearTimeout(aiStreamTimeoutRef.current);

    const askTime = new Date().toLocaleTimeString('es-MX', {
      hour: 'numeric',
      minute: '2-digit',
      hour12: true,
    });

    const userMsg: AiChatMessage = {
      id: `ai-u-${Date.now()}`,
      role: 'user',
      text: prompt,
      time: askTime,
      dateGroup: 'Hoy · Dom 22 nov',
    };
    setAiMessages((prev) => [...prev, userMsg]);

    const reply = generateLocalCoparentingReply(prompt);
    const nextFollowUps = pickDistinctFollowUps(
      reply.followUpPrompts,
      aiSuggestedPromptsRef.current,
      prompt
    );
    const botId = `ai-a-${Date.now() + 1}`;

    // Under prefers-reduced-motion, display full response immediately without streaming
    if (reduced) {
      setIsAiTyping(false);
      setStreamingAiId(null);
      setAiMessages((prev) => [
        ...prev,
        {
          id: botId,
          role: 'assistant',
          text: reply.text,
          time: askTime,
          dateGroup: 'Hoy · Dom 22 nov',
          suggestedDraft: reply.suggestedDraft,
        },
      ]);
      setAiSuggestedPrompts(nextFollowUps);
      return;
    }

    const tokens = reply.text.match(/\S+\s*/g) ?? [reply.text];
    const shortConnectors = new Set([
      'a',
      'al',
      'con',
      'de',
      'del',
      'el',
      'en',
      'la',
      'las',
      'lo',
      'los',
      'o',
      'por',
      'que',
      'se',
      'su',
      'un',
      'una',
      'y',
    ]);

    const computeTokenDelay = (token: string, index: number): number => {
      const trimmed = token.trim();
      const jitter = ((index * 17) % 19) - 6; // deterministic subtle organic variation
      if (token.includes('\n')) return Math.max(160, 225 + jitter);
      if (/[.!?…]$/.test(trimmed)) return Math.max(155, 210 + jitter);
      if (/[,;:]$/.test(trimmed)) return Math.max(105, 130 + jitter);
      if (shortConnectors.has(trimmed.toLowerCase())) return Math.max(22, 28 + Math.round(jitter / 3));
      if (trimmed.length >= 9) return Math.max(42, 54 + jitter);
      return Math.max(28, 40 + jitter);
    };

    setIsAiTyping(true);
    setStreamingAiId(null);

    aiTimerRef.current = window.setTimeout(() => {
      setIsAiTyping(false);
      setStreamingAiId(botId);

      let wordIndex = 1;
      const replyTime = new Date().toLocaleTimeString('es-MX', {
        hour: 'numeric',
        minute: '2-digit',
        hour12: true,
      });
      setAiMessages((prev) => [
        ...prev,
        {
          id: botId,
          role: 'assistant',
          text: tokens[0] ?? '',
          time: replyTime,
          dateGroup: 'Hoy · Dom 22 nov',
        },
      ]);

      if (tokens.length <= 1) {
        setAiMessages((prev) =>
          prev.map((m) =>
            m.id === botId
              ? { ...m, text: reply.text, suggestedDraft: reply.suggestedDraft }
              : m
          )
        );
        setStreamingAiId(null);
        setAiSuggestedPrompts(nextFollowUps);
        return;
      }

      const scheduleNextWord = (prevToken: string, prevIdx: number) => {
        const delayMs = computeTokenDelay(prevToken, prevIdx);
        aiStreamTimeoutRef.current = window.setTimeout(() => {
          wordIndex += 1;
          if (wordIndex >= tokens.length) {
            aiStreamTimeoutRef.current = null;
            setAiMessages((prev) =>
              prev.map((m) =>
                m.id === botId
                  ? { ...m, text: reply.text, suggestedDraft: reply.suggestedDraft }
                  : m
              )
            );
            setStreamingAiId(null);
            setAiSuggestedPrompts(nextFollowUps);
          } else {
            const partialText = tokens.slice(0, wordIndex).join('');
            setAiMessages((prev) =>
              prev.map((m) => (m.id === botId ? { ...m, text: partialText } : m))
            );
            scheduleNextWord(tokens[wordIndex - 1] ?? '', wordIndex);
          }
        }, delayMs);
      };

      scheduleNextWord(tokens[0] ?? '', 0);
    }, 240);
  };

  const handleUseDraftInMessages = (draft: string) => {
    setAiDraftForChat(draft);
    navigateTo('mensajes', 1);
    triggerToast('Borrador listo para revisar y enviar');
  };

  const handleToggleHomework = (childId: ChildId, homeworkId: string) => {
    setSchoolRecords((prev) => ({
      ...prev,
      [childId]: {
        ...prev[childId],
        homework: prev[childId].homework.map((hw) =>
          hw.id === homeworkId ? { ...hw, done: !hw.done } : hw
        ),
      },
    }));
  };

  const handleToggleTask = (id: string) => {
    triggerAndroidHaptic('confirm');
    setTasks((prev) => prev.map((t) => (t.id === id ? { ...t, done: !t.done } : t)));
  };

  const handlePostponeTask = (id: string) => {
    const target = tasks.find((t) => t.id === id);
    if (!target) return;
    const prevDue = target.dueLabel;
    triggerAndroidHaptic('tap');
    setTasks((prev) =>
      prev.map((t) => (t.id === id ? { ...t, dueLabel: 'Mañana · Lun 23 nov' } : t))
    );
    triggerToast(`Pospuesto para mañana: ${target.title}`, {
      undoLabel: 'Deshacer',
      onUndo: () => {
        setTasks((prev) =>
          prev.map((t) => (t.id === id ? { ...t, dueLabel: prevDue } : t))
        );
        triggerToast(`Fecha restaurada: ${target.title}`);
      },
    });
  };

  const handleAddTask = (title: string, child: ChildFilter) => {
    const item: TaskItem = {
      id: `t-${Date.now()}`,
      title,
      category: 'Hogar',
      child,
      dueLabel: 'Esta semana',
      done: false,
      emoji: '📌',
    };
    setTasks((prev) => [item, ...prev]);
    triggerToast('Pendiente agregado a la lista');
  };

  const handleToggleDiaryLike = (id: string) => {
    setDiaryEntries((prev) =>
      prev.map((entry) => {
        if (entry.id !== id) return entry;
        const nextLiked = !entry.likedByMe;
        return {
          ...entry,
          likedByMe: nextLiked,
          likes: nextLiked ? entry.likes + 1 : Math.max(0, entry.likes - 1),
        };
      })
    );
  };

  const handleAddDiaryEntry = (entry: {
    childId: ChildId;
    title: string;
    story: string;
    emoji: string;
  }) => {
    const created: DiaryEntry = {
      id: `dia-${Date.now()}`,
      childId: entry.childId,
      title: entry.title,
      story: entry.story,
      emoji: entry.emoji,
      dateLabel: 'Domingo 22 de noviembre · Hoy',
      author: 'Mariana',
      likes: 1,
      likedByMe: true,
    };
    setDiaryEntries((prev) => [created, ...prev]);
    triggerToast('Recuerdo guardado en el Diario');
  };

  return (
    <MotionConfig reducedMotion="user">
      <div className="min-h-dvh bg-[#E8EFFA] dark:bg-[#050B16] flex justify-center transition-colors duration-200">
        {/* Centered Phone-Width Mobile App Shell */}
        <div className="relative w-full max-w-[430px] min-h-dvh ui-glass-canvas shadow-[0_0_64px_rgba(30,58,138,0.14)] dark:shadow-[0_0_72px_rgba(0,0,0,0.72)] overflow-x-clip transition-colors duration-200">
          {/* Layer 0: Living Multi-Chromatic Atmospheric Light Field (refracts dynamically through Liquid Glass) */}
          <div
            aria-hidden="true"
            className="pointer-events-none fixed inset-y-0 left-1/2 -translate-x-1/2 w-full max-w-[430px] overflow-hidden z-0"
          >
            <div className="absolute -top-24 -left-24 w-[380px] h-[380px] rounded-full ui-ambient-orb-ocean animate-liquid-orb-a" />
            <div className="absolute top-[10%] -right-28 w-[340px] h-[340px] rounded-full ui-ambient-orb-sky animate-liquid-orb-b" />
            <div className="absolute top-[38%] -left-28 w-[360px] h-[360px] rounded-full ui-ambient-orb-indigo animate-liquid-orb-b" />
            <div className="absolute top-[62%] right-[-22%] w-[320px] h-[320px] rounded-full ui-ambient-orb-amber animate-liquid-orb-a" />
            <div className="absolute -bottom-24 left-[-14%] w-[370px] h-[370px] rounded-full ui-ambient-orb-coral animate-liquid-orb-a" />
          </div>
          {/* Live Edge-Swipe Back Indicator Pill (when dragging from left edge on secondary screens) */}
          {isEdgeBackDragging && !reduced && (
            <div
              aria-hidden="true"
              style={{
                opacity: Math.min(1, swipeOffsetX / 72),
                transform: `translate3d(${Math.min(18, swipeOffsetX * 0.2)}px, -50%, 0)`,
              }}
              className="pointer-events-none fixed top-1/2 left-2 z-40 w-10 h-10 rounded-full bg-[#1E3A8A] dark:bg-[#1D4ED8] text-white shadow-lg flex items-center justify-center"
            >
              <ChevronLeft className="w-5 h-5" />
            </div>
          )}

          <LayoutGroup id="coparenting-shared-transitions">
            <main
              className="relative z-10 overflow-x-clip"
              onTouchStart={handleTouchStart}
              onTouchMove={handleTouchMove}
              onTouchEnd={handleTouchEnd}
              onTouchCancel={() => {
                swipeRef.current = null;
                setSwipeOffsetX(0);
                setIsEdgeBackDragging(false);
              }}
              style={
                !reduced && swipeOffsetX !== 0
                  ? {
                      transform: `translate3d(${swipeOffsetX}px, 0, 0)`,
                      transition: 'none',
                    }
                  : {
                      transform: 'translate3d(0, 0, 0)',
                      transition: reduced
                        ? 'none'
                        : `transform ${MOTION_TOKENS.durations.screenMs}ms cubic-bezier(0.22, 1, 0.36, 1)`,
                    }
              }
            >
              <AnimatePresence mode="popLayout" initial={false} custom={navDirection}>
                <AnimatedScreen
                  key={activeScreen}
                  screenKey={activeScreen}
                  direction={navDirection}
                  layout={!reduced}
                >
                  {activeScreen === 'inicio' && (
                    <HomeScreen
                      childFilter={childFilter}
                      onChangeChildFilter={setChildFilter}
                      checklist={checklist}
                      onToggleChecklist={handleToggleChecklist}
                      agenda={agenda}
                      onToggleAgenda={handleToggleAgenda}
                      expenses={expenses}
                      partialPaidMxn={partialPaidMxn}
                      isSettleOpen={showSettleModal}
                      diaryEntries={diaryEntries}
                      onNavigate={navigateTo}
                      onOpenNextExchange={handleOpenNextExchangeInCalendar}
                      onOpenSettle={() => openSettleModal('total')}
                      onOpenSettings={() => setShowSettings(true)}
                      unreadNotifications={unreadNotificationsCount}
                      unreadMessages={unreadMessages}
                      onOpenNotifications={() => setShowNotifications(true)}
                      handoffConfirmedAt={handoffConfirmedAt}
                      onConfirmHandoff={handleConfirmHandoff}
                      onOpenEmergencyKit={() => setShowEmergencyKit(true)}
                      onOpenWhatsAppShare={(mode) => setWhatsAppShareMode(mode)}
                      onRefresh={() => handleScreenRefresh('Inicio')}
                    />
                  )}

                  {activeScreen === 'calendario' && (
                    <CalendarScreen
                      initialSelectedDay={calendarInitialDay}
                      openProposalTrigger={calendarProposalTrigger}
                      onOpenWhatsAppShare={(mode) => setWhatsAppShareMode(mode)}
                      onSendCustodyReminder={handleSendCustodyReminder}
                      onRefresh={() => handleScreenRefresh('Calendario')}
                    />
                  )}

                  {activeScreen === 'gastos' && (
                    <ExpensesScreen
                      expenses={expenses}
                      settlements={settlements}
                      partialPaidMxn={partialPaidMxn}
                      isSettleOpen={showSettleModal}
                      onOpenAddExpense={openAddExpense}
                      onOpenSettle={() => openSettleModal('total')}
                      onOpenPartialSettle={() => openSettleModal('parcial')}
                      onResetPartialPayment={handleResetPartialPayment}
                      onApproveExpense={handleApproveExpense}
                      onRejectExpense={handleRejectExpense}
                      onRestoreExpense={handleRestoreExpense}
                      onDeleteExpense={handleDeleteExpense}
                      onSendPaymentReminder={handleSendPaymentReminder}
                      onOpenWhatsAppShare={(mode) => setWhatsAppShareMode(mode)}
                      onRefresh={() => handleScreenRefresh('Gastos 50/50')}
                    />
                  )}

                  {activeScreen === 'ia' && (
                    <AiAssistantScreen
                      messages={aiMessages}
                      suggestedPrompts={aiSuggestedPrompts}
                      onAskAi={handleAskAi}
                      isAiTyping={isAiTyping}
                      streamingMessageId={streamingAiId}
                      onUseDraftInMessages={handleUseDraftInMessages}
                      onAttachmentHint={handleAttachmentHint}
                    />
                  )}

                  {activeScreen === 'mensajes' && (
                    <MessagesScreen
                      messages={messages}
                      onSendMessage={handleSendMessage}
                      isCarlosTyping={isCarlosTyping}
                      draftFromAi={aiDraftForChat}
                      onClearDraft={() => setAiDraftForChat(undefined)}
                      onAttachmentHint={handleAttachmentHint}
                    />
                  )}

                  {activeScreen === 'salud' && <HealthScreen onBack={handleBackToHome} />}

                  {activeScreen === 'escuela' && (
                    <SchoolScreen
                      schoolRecords={schoolRecords}
                      onToggleHomework={handleToggleHomework}
                      onBack={handleBackToHome}
                    />
                  )}

                  {activeScreen === 'documentos' && <DocumentsScreen onBack={handleBackToHome} />}

                  {activeScreen === 'tareas' && (
                    <TasksScreen
                      tasks={tasks}
                      focusInputTrigger={tasksFocusTrigger}
                      onToggleTask={handleToggleTask}
                      onPostponeTask={handlePostponeTask}
                      onAddTask={handleAddTask}
                      onBack={handleBackToHome}
                    />
                  )}

                  {activeScreen === 'diario' && (
                    <DiaryScreen
                      entries={diaryEntries}
                      openAddTrigger={diaryAddTrigger}
                      onToggleLike={handleToggleDiaryLike}
                      onAddEntry={handleAddDiaryEntry}
                      onBack={handleBackToHome}
                    />
                  )}

                  {activeScreen === 'reportes' && (
                    <ReportsScreen
                      expenses={expenses}
                      partialPaidMxn={partialPaidMxn}
                      theme={resolvedTheme}
                      onBack={handleBackToHome}
                    />
                  )}
                </AnimatedScreen>
              </AnimatePresence>
            </main>

            {/* Bottom Floating Toast Feedback with functional «Deshacer» */}
            <AnimatePresence>
              {toast && (
                <motion.div
                  key={toast.id}
                  role="status"
                  aria-live="polite"
                  initial={reduced ? { opacity: 0 } : { opacity: 0, y: 24, scale: 0.96 }}
                  animate={{ opacity: 1, y: 0, scale: 1 }}
                  exit={reduced ? { opacity: 0 } : { opacity: 0, y: 16, scale: 0.97 }}
                  transition={reduced ? REDUCED_FADE_TRANSITION : SPRING_FAST}
                  className="fixed bottom-[106px] left-1/2 -translate-x-1/2 z-50 w-[calc(100%-2rem)] max-w-[390px] bg-[#1E3A8A]/74 dark:bg-[#1D4ED8]/66 backdrop-blur-2xl border border-white/38 dark:border-[#BFDBFE]/42 text-white type-label px-4 py-3 rounded-2xl shadow-[0_14px_34px_rgba(30,58,138,0.34),inset_0_1px_0_rgba(255,255,255,0.38)] flex items-center justify-between gap-3"
                >
                  <div className="flex items-center gap-2 min-w-0">
                    <CheckCircle2 className="w-4 h-4 shrink-0 text-[#93C5FD]" />
                    <span className="text-left leading-snug">{toast.message}</span>
                  </div>
                  {toast.onUndo && (
                    <button
                      type="button"
                      onClick={() => {
                        const undoFn = toast.onUndo;
                        setToast(null);
                        undoFn?.();
                      }}
                      className="press-spring min-h-[36px] px-3 rounded-xl bg-white/16 hover:bg-white/24 text-white font-display font-bold type-label inline-flex items-center gap-1 shrink-0 cursor-pointer"
                    >
                      <Undo2 className="w-3.5 h-3.5 shrink-0" />
                      <span>{toast.undoLabel ?? 'Deshacer'}</span>
                    </button>
                  )}
                </motion.div>
              )}
            </AnimatePresence>

            {/* Minimalist Bottom Navigation */}
            <BottomNav
              activeScreen={activeScreen}
              onNavigate={(screen) => navigateTo(screen)}
              onOpenAddExpense={toggleAddExpense}
              onQuickProposeCustody={handleQuickProposeCustody}
              onQuickAddTask={handleQuickAddTask}
              onQuickAddDiary={handleQuickAddDiary}
              onQuickNewMessage={handleQuickNewMessage}
              onOpenEmergencyKit={() => setShowEmergencyKit(true)}
              onOpenMoreMenu={() => setShowMoreMenu(true)}
              unreadMessages={unreadMessages}
              isAddExpenseOpen={showAddExpense}
              fabButtonRef={fabButtonRef}
              swipeOffsetX={swipeOffsetX}
              showFirstTimeHint={
                showFabHint &&
                !showWelcome &&
                !showNotifications &&
                !showMoreMenu &&
                !showSettings &&
                !showSettleModal &&
                !showEmergencyKit &&
                !whatsAppShareMode
              }
              onDismissHint={dismissFabHint}
            />

            {/* Sheets & Modals */}
            <NotificationsSheet
              open={showNotifications}
              notifications={notifications}
              onMarkAsRead={handleMarkNotificationRead}
              onMarkAllAsRead={handleMarkAllNotificationsRead}
              onClose={() => setShowNotifications(false)}
            />

            <MoreMenuSheet
              open={showMoreMenu}
              activeScreen={activeScreen}
              themePreference={themePreference}
              resolvedTheme={resolvedTheme}
              onClose={() => setShowMoreMenu(false)}
              onSelect={(screen) => navigateTo(screen)}
              onOpenSettings={() => setShowSettings(true)}
            />

            <SettingsSheet
              open={showSettings}
              themePreference={themePreference}
              resolvedTheme={resolvedTheme}
              textSize={textSize}
              onChangePreference={handleChangeThemePreference}
              onChangeTextSize={handleChangeTextSize}
              onReplayWelcome={handleReplayWelcome}
              onShowFabHintAgain={handleShowFabHintAgain}
              onClose={() => setShowSettings(false)}
            />

            <WelcomeOnboarding
              open={showWelcome}
              onComplete={handleCompleteWelcome}
            />

            <AddExpenseSheet
              open={showAddExpense}
              onClose={() => setShowAddExpense(false)}
              onAddExpense={handleAddExpense}
              returnFocusRef={fabButtonRef}
            />

            <SettleModal
              open={showSettleModal}
              expenses={expenses}
              partialPaidMxn={partialPaidMxn}
              initialMode={settleModalMode}
              onClose={() => setShowSettleModal(false)}
              onConfirmSettle={handleConfirmSettle}
              onConfirmPartialSettle={handleConfirmPartialSettle}
            />

            <EmergencyKitSheet
              open={showEmergencyKit}
              onClose={() => setShowEmergencyKit(false)}
              onNotify={(msg) => triggerToast(msg)}
            />

            <WhatsAppShareSheet
              open={Boolean(whatsAppShareMode)}
              initialMode={whatsAppShareMode ?? 'balance'}
              expenses={expenses}
              partialPaidMxn={partialPaidMxn}
              onClose={() => setWhatsAppShareMode(null)}
              onNotify={(msg) => triggerToast(msg)}
            />
          </LayoutGroup>
        </div>
      </div>
    </MotionConfig>
  );
}
