import { useEffect, useMemo, useState } from 'react';
import {
  ActivityIndicator,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import { getApiSetupState } from '../config/api';
import { useActiveFamily } from '../hooks/useActiveFamily';
import { useFamilySubscription } from '../hooks/useFamilySubscription';
import {
  subscribeToAuthState,
  type AppUser,
} from '../services/auth/emailAuth';
import {
  createFamilyEvent,
  subscribeFamilyEvents,
} from '../services/core/coreRepository';
import { subscribeChildProfiles } from '../services/family/familyRepository';
import type { ChildProfile } from '../domain/family';
import type { FamilyEvent } from '../domain/core';
import { EVENT_STATUS } from '../domain/core';
import { colors, spacing, radius, typography } from '../theme';

const MONTH_NAMES = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
];

function eventStatusLabel(status: FamilyEvent['status']) {
  const labels: Record<string, string> = {
    confirmed: 'Confirmado',
    planning: 'Planeando',
    canceled: 'Cancelado',
  };
  return labels[status] ?? status;
}

function eventStatusColor(status: FamilyEvent['status']) {
  if (status === EVENT_STATUS.CONFIRMED) return '#16a34a';
  if (status === EVENT_STATUS.CANCELED) return colors.error;
  return colors.statusPending;
}

export function CalendarScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const [user, setUser] = useState<AppUser | null>(null);
  const [familyEvents, setFamilyEvents] = useState<FamilyEvent[]>([]);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [showAddForm, setShowAddForm] = useState(false);

  const now = new Date();
  const [viewYear, setViewYear] = useState(now.getFullYear());
  const [viewMonth, setViewMonth] = useState(now.getMonth());

  const { activeFamilyId } = useActiveFamily({
    apiConfigured: apiState.configured,
    userId: user?.uid ?? null,
  });

  const { hasEssentialAccess } = useFamilySubscription({
    familyId: activeFamilyId,
    apiConfigured: apiState.configured,
  });

  useEffect(() => {
    if (!apiState.configured) return;
    return subscribeToAuthState(setUser);
  }, [apiState.configured]);

  useEffect(() => {
    if (!activeFamilyId || !apiState.configured) {
      setFamilyEvents([]);
      setChildProfiles([]);
      return;
    }
    const unsub1 = subscribeFamilyEvents(activeFamilyId, setFamilyEvents, () => {});
    const unsub2 = subscribeChildProfiles(activeFamilyId, setChildProfiles, () => {});
    return () => { unsub1(); unsub2(); };
  }, [activeFamilyId, apiState.configured]);

  const monthEvents = useMemo(() => {
    const prefix = `${viewYear}-${String(viewMonth + 1).padStart(2, '0')}`;
    return familyEvents
      .filter((e) => e.date.startsWith(prefix))
      .sort((a, b) => a.date.localeCompare(b.date));
  }, [familyEvents, viewYear, viewMonth]);

  function prevMonth() {
    if (viewMonth === 0) { setViewMonth(11); setViewYear((y) => y - 1); }
    else setViewMonth((m) => m - 1);
  }

  function nextMonth() {
    if (viewMonth === 11) { setViewMonth(0); setViewYear((y) => y + 1); }
    else setViewMonth((m) => m + 1);
  }

  function childName(childId: string) {
    return childProfiles.find((c) => c.id === childId)?.displayName ?? '—';
  }

  async function handleQuickAddEvent() {
    if (!user || !activeFamilyId || !hasEssentialAccess) {
      setStatusMessage('Se requiere sesión activa, familia y acceso Esencial.');
      return;
    }
    const activeChild = childProfiles.find((c) => c.isActive);
    if (!activeChild) {
      setStatusMessage('No hay perfiles de hijos activos.');
      return;
    }
    const todayDate = new Date().toISOString().slice(0, 10);
    try {
      setIsLoading(true);
      setStatusMessage('Creando evento...');
      await createFamilyEvent({
        familyId: activeFamilyId,
        childId: activeChild.id,
        title: 'Nuevo evento',
        date: todayDate,
      });
      setStatusMessage('Evento creado.');
      setShowAddForm(false);
    } catch (e) {
      setStatusMessage(e instanceof Error ? e.message : 'Error al crear evento.');
    } finally {
      setIsLoading(false);
    }
  }

  return (
    <View style={styles.screen}>
      <ScrollView contentContainerStyle={styles.content}>
        {/* Month navigation */}
        <View style={styles.monthNav}>
          <TouchableOpacity onPress={prevMonth} style={styles.navBtn}>
            <MaterialIcons name="chevron-left" size={28} color={colors.primary} />
          </TouchableOpacity>
          <Text style={styles.monthTitle}>
            {MONTH_NAMES[viewMonth]} {viewYear}
          </Text>
          <TouchableOpacity onPress={nextMonth} style={styles.navBtn}>
            <MaterialIcons name="chevron-right" size={28} color={colors.primary} />
          </TouchableOpacity>
        </View>

        {/* Status / access warning */}
        {!activeFamilyId && (
          <View style={styles.warningCard}>
            <MaterialIcons name="info-outline" size={20} color={colors.statusPending} />
            <Text style={styles.warningText}>
              Ve a la pestaña Familia para crear o unirte a una familia.
            </Text>
          </View>
        )}

        {activeFamilyId && !hasEssentialAccess && (
          <View style={styles.warningCard}>
            <MaterialIcons name="lock-outline" size={20} color={colors.statusPending} />
            <Text style={styles.warningText}>
              Activa tu suscripción Esencial para crear y ver eventos.
            </Text>
          </View>
        )}

        {statusMessage && (
          <View style={styles.messageCard}>
            <Text style={styles.messageText}>{statusMessage}</Text>
          </View>
        )}

        {/* Events list */}
        {isLoading ? (
          <ActivityIndicator color={colors.primary} style={{ marginTop: spacing.xl }} />
        ) : monthEvents.length === 0 ? (
          <View style={styles.emptyCard}>
            <MaterialIcons name="event-note" size={48} color={colors.outline} />
            <Text style={styles.emptyTitle}>Sin eventos este mes</Text>
            <Text style={styles.emptySubtitle}>
              Toca el botón + para agregar un evento familiar.
            </Text>
          </View>
        ) : (
          <View style={styles.eventsList}>
            {monthEvents.map((event) => (
              <View key={event.id} style={styles.eventCard}>
                <View style={styles.eventLeft}>
                  <View style={styles.dateBadge}>
                    <Text style={styles.dateDay}>
                      {event.date.slice(8, 10)}
                    </Text>
                    <Text style={styles.dateMon}>
                      {MONTH_NAMES[parseInt(event.date.slice(5, 7)) - 1].slice(0, 3)}
                    </Text>
                  </View>
                </View>
                <View style={styles.eventBody}>
                  <Text style={styles.eventTitle}>{event.title}</Text>
                  <Text style={styles.eventMeta}>
                    {childName(event.childId)}
                    {event.time ? ` · ${event.time}` : ''}
                  </Text>
                  {event.location ? (
                    <View style={styles.locationRow}>
                      <MaterialIcons name="place" size={12} color={colors.outline} />
                      <Text style={styles.locationText}>{event.location}</Text>
                    </View>
                  ) : null}
                </View>
                <View
                  style={[
                    styles.statusChip,
                    { backgroundColor: `${eventStatusColor(event.status)}18` },
                  ]}
                >
                  <Text
                    style={[styles.statusChipText, { color: eventStatusColor(event.status) }]}
                  >
                    {eventStatusLabel(event.status)}
                  </Text>
                </View>
              </View>
            ))}
          </View>
        )}
      </ScrollView>

      {/* FAB */}
      {activeFamilyId && hasEssentialAccess && (
        <TouchableOpacity
          style={styles.fab}
          onPress={handleQuickAddEvent}
          disabled={isLoading}
        >
          <MaterialIcons name="add" size={28} color={colors.onPrimary} />
        </TouchableOpacity>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    padding: spacing.xl,
    paddingBottom: 90,
    gap: spacing.lg,
  },
  monthNav: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: radius.md,
    padding: spacing.sm,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  navBtn: {
    padding: spacing.sm,
  },
  monthTitle: {
    ...typography.headlineH2,
    color: colors.onBackground,
  },
  warningCard: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.sm,
    backgroundColor: '#fff7ed',
    borderRadius: radius.md,
    padding: spacing.lg,
    borderWidth: 1,
    borderColor: '#fed7aa',
  },
  warningText: {
    ...typography.labelSm,
    color: colors.statusPending,
    flex: 1,
  },
  messageCard: {
    backgroundColor: '#fefce8',
    borderRadius: radius.md,
    padding: spacing.md,
    borderWidth: 1,
    borderColor: '#fde68a',
  },
  messageText: {
    ...typography.labelSm,
    color: '#92400e',
  },
  emptyCard: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.md,
    padding: spacing.xxl,
    alignItems: 'center',
    gap: spacing.md,
    marginTop: spacing.xl,
  },
  emptyTitle: {
    ...typography.headlineH2,
    color: colors.onBackground,
  },
  emptySubtitle: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
    textAlign: 'center',
  },
  eventsList: {
    gap: spacing.md,
  },
  eventCard: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: radius.md,
    padding: spacing.lg,
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  eventLeft: {},
  dateBadge: {
    width: 44,
    height: 52,
    borderRadius: radius.sm,
    backgroundColor: colors.surfaceContainer,
    alignItems: 'center',
    justifyContent: 'center',
    gap: 1,
  },
  dateDay: {
    ...typography.headlineH2,
    color: colors.primary,
  },
  dateMon: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
    textTransform: 'uppercase',
  },
  eventBody: {
    flex: 1,
    gap: 3,
  },
  eventTitle: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  eventMeta: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  locationRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 3,
  },
  locationText: {
    ...typography.caption,
    color: colors.outline,
  },
  statusChip: {
    borderRadius: radius.full,
    paddingHorizontal: spacing.sm,
    paddingVertical: 3,
    alignSelf: 'flex-start',
  },
  statusChipText: {
    ...typography.caption,
    fontFamily: 'Inter_600SemiBold',
  },
  fab: {
    position: 'absolute',
    bottom: 24,
    right: 24,
    width: 56,
    height: 56,
    borderRadius: 28,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
    elevation: 6,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 3 },
    shadowOpacity: 0.2,
    shadowRadius: 6,
  },
});
