import { useMemo, useState } from 'react';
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
import { getRevenueCatSetupState } from '../config/revenueCat';
import { useActiveFamily } from '../hooks/useActiveFamily';
import { useFamilySubscription } from '../hooks/useFamilySubscription';
import {
  subscribeToAuthState,
  type AppUser,
} from '../services/auth/emailAuth';
import {
  subscribeFamilyEvents,
  subscribeFamilyExpenses,
} from '../services/core/coreRepository';
import {
  subscribeChildProfiles,
  subscribeFamilyMembers,
} from '../services/family/familyRepository';
import type { ChildProfile, FamilyMember } from '../domain/family';
import type { FamilyEvent, FamilyExpense } from '../domain/core';
import { SUBSCRIPTION_STATUS } from '../domain/subscriptions';
import { configureRevenueCatForFamily } from '../services/billing/revenueCat';
import { colors, spacing, radius, typography } from '../theme';
import { useEffect } from 'react';

function formatMXN(amount: number) {
  return new Intl.NumberFormat('es-MX', {
    currency: 'MXN',
    style: 'currency',
    maximumFractionDigits: 0,
  }).format(amount);
}

function formatDate(dateStr: string) {
  const d = new Date(dateStr + 'T00:00:00');
  return d.toLocaleDateString('es-MX', { day: 'numeric', month: 'short' });
}

export function HomeScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const revenueCatState = useMemo(() => getRevenueCatSetupState(), []);
  const [user, setUser] = useState<AppUser | null>(null);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [familyMembers, setFamilyMembers] = useState<FamilyMember[]>([]);
  const [familyEvents, setFamilyEvents] = useState<FamilyEvent[]>([]);
  const [familyExpenses, setFamilyExpenses] = useState<FamilyExpense[]>([]);
  const [selectedChild, setSelectedChild] = useState<string | 'all'>('all');

  const { activeFamilyId, isLoadingActiveFamily } = useActiveFamily({
    apiConfigured: apiState.configured,
    userId: user?.uid ?? null,
  });

  const { subscription, isLoadingSubscription, hasEssentialAccess } =
    useFamilySubscription({
      familyId: activeFamilyId,
      apiConfigured: apiState.configured,
    });

  useEffect(() => {
    if (!apiState.configured) return;
    return subscribeToAuthState(setUser);
  }, [apiState.configured]);

  useEffect(() => {
    if (!activeFamilyId || !apiState.configured) {
      setChildProfiles([]);
      setFamilyMembers([]);
      return;
    }
    const unsub1 = subscribeChildProfiles(activeFamilyId, setChildProfiles, () => {});
    const unsub2 = subscribeFamilyMembers(activeFamilyId, setFamilyMembers, () => {});
    return () => { unsub1(); unsub2(); };
  }, [activeFamilyId, apiState.configured]);

  useEffect(() => {
    if (!activeFamilyId || !apiState.configured) {
      setFamilyEvents([]);
      setFamilyExpenses([]);
      return;
    }
    const unsub1 = subscribeFamilyEvents(activeFamilyId, setFamilyEvents, () => {});
    const unsub2 = subscribeFamilyExpenses(activeFamilyId, setFamilyExpenses, () => {});
    return () => { unsub1(); unsub2(); };
  }, [activeFamilyId, apiState.configured]);

  useEffect(() => {
    if (!revenueCatState.configuredForCurrentPlatform || !activeFamilyId) return;
    configureRevenueCatForFamily(activeFamilyId).catch(() => {});
  }, [activeFamilyId, revenueCatState.configuredForCurrentPlatform]);

  const activeChildren = childProfiles.filter((c) => c.isActive);
  const activeMembers = familyMembers.filter((m) => m.isActive);
  const familyName = activeFamilyId
    ? (activeChildren[0]?.familyId ? `Familia` : 'Mi familia')
    : 'Mi familia';
  const greeting = user?.displayName
    ? `Hola, ${user.displayName.split(' ')[0]}`
    : 'Bienvenido';

  const visibleChildIds =
    selectedChild === 'all' ? activeChildren.map((child) => child.id) : [selectedChild];
  const visibleEvents = familyEvents.filter((event) => visibleChildIds.includes(event.childId));
  const visibleExpenses = familyExpenses.filter((expense) => visibleChildIds.includes(expense.childId));
  const totalExpenses = visibleExpenses.reduce((sum, e) => sum + e.amountMXN, 0);
  const pendingExpenses = visibleExpenses.filter((expense) => expense.status !== 'settled');
  const upcomingEvents = visibleEvents
    .filter((e) => e.date >= new Date().toISOString().slice(0, 10))
    .slice(0, 3);
  const recentExpenses = visibleExpenses.slice(0, 3);
  const balanceLabel = pendingExpenses.length > 0 ? 'Balance Actual' : 'Resumen Familiar';

  const isLoading = isLoadingActiveFamily || isLoadingSubscription;

  const isSubscriptionActive =
    subscription.status === SUBSCRIPTION_STATUS.ACTIVE ||
    subscription.status === SUBSCRIPTION_STATUS.TRIALING;

  if (isLoading) {
    return (
      <View style={styles.loadingContainer}>
        <ActivityIndicator size="large" color={colors.primary} />
        <Text style={styles.loadingText}>Cargando...</Text>
      </View>
    );
  }

  return (
    <ScrollView style={styles.screen} contentContainerStyle={styles.content}>
      {/* Header */}
      <View style={styles.header}>
        <View>
          <Text style={styles.greeting}>{greeting}</Text>
          <Text style={styles.familyName}>{familyName}</Text>
        </View>
        <View style={styles.avatarCircle}>
          <Text style={styles.avatarText}>
            {(user?.displayName ?? 'U')[0].toUpperCase()}
          </Text>
        </View>
      </View>

      {/* Child selector */}
      {activeFamilyId && activeChildren.length > 0 && (
        <View>
          <Text style={styles.childSelectorLabel}>HIJOS</Text>
          <ScrollView horizontal showsHorizontalScrollIndicator={false}>
            <View style={styles.childSelectorRow}>
              <TouchableOpacity
                style={styles.childChip}
                onPress={() => setSelectedChild('all')}
              >
                <View style={[styles.childAvatar, selectedChild === 'all' && styles.childAvatarActive]}>
                  <MaterialIcons name="groups-2" size={28} color={selectedChild === 'all' ? colors.onPrimary : colors.primary} />
                </View>
                <Text style={[styles.childChipName, selectedChild === 'all' && styles.childChipNameActive]}>
                  Ambos
                </Text>
              </TouchableOpacity>
              {activeChildren.map((child) => (
                <TouchableOpacity
                  key={child.id}
                  style={styles.childChip}
                  onPress={() => setSelectedChild(child.id)}
                >
                  <View style={[styles.childAvatar, selectedChild === child.id && styles.childAvatarActive]}>
                    <Text style={[styles.childAvatarText, selectedChild === child.id && { color: colors.onPrimary }]}>
                      {child.displayName[0].toUpperCase()}
                    </Text>
                  </View>
                  <Text style={[styles.childChipName, selectedChild === child.id && styles.childChipNameActive]}>
                    {child.displayName.split(' ')[0]}
                  </Text>
                </TouchableOpacity>
              ))}
            </View>
          </ScrollView>
        </View>
      )}

      {activeFamilyId && hasEssentialAccess && (
        <View style={styles.balanceHero}>
          <Text style={styles.balanceHeroLabel}>{balanceLabel}</Text>
          <Text style={styles.balanceHeroAmount}>{formatMXN(totalExpenses)}</Text>
          <Text style={styles.balanceHeroMeta}>
            {pendingExpenses.length > 0
              ? `${pendingExpenses.length} gastos pendientes de conciliacion`
              : `${activeMembers.length} adultos coordinando el espacio familiar`}
          </Text>
          <TouchableOpacity style={styles.balanceHeroButton}>
            <Text style={styles.balanceHeroButtonText}>Ver detalle</Text>
          </TouchableOpacity>
        </View>
      )}

      {/* Quick actions grid */}
      {activeFamilyId && hasEssentialAccess && (
        <View style={styles.actionsGrid}>
          <View style={styles.actionCard}>
            <View style={[styles.actionIcon, { backgroundColor: '#dcfce7' }]}>
              <MaterialIcons name="attach-money" size={22} color={colors.secondary} />
            </View>
            <Text style={styles.actionLabel}>Gasto</Text>
          </View>
          <View style={styles.actionCard}>
            <View style={[styles.actionIcon, { backgroundColor: colors.surfaceContainer }]}>
              <MaterialIcons name="event" size={22} color={colors.primary} />
            </View>
            <Text style={styles.actionLabel}>Evento</Text>
          </View>
          <View style={styles.actionCard}>
            <View style={[styles.actionIcon, { backgroundColor: '#fef9c3' }]}>
              <MaterialIcons name="check-circle-outline" size={22} color={colors.statusPending} />
            </View>
            <Text style={styles.actionLabel}>Tarea</Text>
          </View>
          <View style={styles.actionCard}>
            <View style={[styles.actionIcon, { backgroundColor: colors.categoryClothing }]}>
              <MaterialIcons name="photo-library" size={22} color="#7c3aed" />
            </View>
            <Text style={styles.actionLabel}>Galería</Text>
          </View>
        </View>
      )}

      {/* IA Mediador banner */}
      {activeFamilyId && (
        <View style={styles.iaBanner}>
          <View style={styles.iaIconWrap}>
            <MaterialIcons name="smart-toy" size={28} color={colors.onPrimary} />
          </View>
          <View style={styles.iaText}>
            <Text style={styles.iaTitle}>Mediador IA</Text>
            <Text style={styles.iaSub}>
              Resuelve desacuerdos o redacta mensajes asertivos con nuestra inteligencia artificial neutral.
            </Text>
            <Text style={styles.iaLink}>Iniciar mediación →</Text>
          </View>
        </View>
      )}

      {/* Subscription banner */}
      {!hasEssentialAccess && activeFamilyId && (
        <View style={styles.subscriptionBanner}>
          <MaterialIcons name="star" size={20} color={colors.onPrimary} />
          <View style={styles.bannerTextWrap}>
            <Text style={styles.bannerTitle}>Activa tu suscripción</Text>
            <Text style={styles.bannerSub}>
              Inicia tu prueba gratuita para usar calendario, gastos y más.
            </Text>
          </View>
        </View>
      )}

      {/* No family state */}
      {!activeFamilyId && (
        <View style={styles.emptyCard}>
          <MaterialIcons name="people" size={48} color={colors.outline} />
          <Text style={styles.emptyTitle}>Sin familia activa</Text>
          <Text style={styles.emptySubtitle}>
            Ve a la pestaña Perfil para crear o unirte a una familia.
          </Text>
        </View>
      )}

      {/* Upcoming events */}
      {activeFamilyId && (
        <View style={styles.section}>
          <View style={styles.sectionHeader}>
            <Text style={styles.sectionTitle}>Próximos Eventos</Text>
            <Text style={styles.seeAll}>Ver todo</Text>
          </View>
          {upcomingEvents.length === 0 ? (
            <Text style={styles.emptyLine}>No hay eventos próximos.</Text>
          ) : (
            upcomingEvents.map((event) => (
              <View key={event.id} style={styles.eventRow}>
                <View style={[styles.eventIconWrap, { backgroundColor: colors.surfaceContainer }]}>
                  <MaterialIcons name="event" size={18} color={colors.primary} />
                </View>
                <View style={styles.eventInfo}>
                  <Text style={styles.eventTitle}>{event.title}</Text>
                  {event.location ? (
                    <View style={styles.locationRow}>
                      <MaterialIcons name="place" size={12} color={colors.outline} />
                      <Text style={styles.eventMeta}>{event.location}</Text>
                    </View>
                  ) : (
                    <Text style={styles.eventMeta}>{formatDate(event.date)}</Text>
                  )}
                </View>
                <View style={[styles.statusDot, event.status === 'confirmed' ? styles.dotGreen : styles.dotOrange]} />
              </View>
            ))
          )}
        </View>
      )}

      {/* Pending tasks placeholder */}
      {activeFamilyId && (
        <View style={styles.section}>
          <View style={styles.sectionHeader}>
            <Text style={styles.sectionTitle}>Tareas Pendientes</Text>
            <Text style={styles.seeAll}>Ver todo</Text>
          </View>
          <Text style={styles.emptyLine}>
            {pendingExpenses.length > 0 ? 'Tienes acuerdos y revisiones por resolver esta semana.' : 'Sin tareas pendientes.'}
          </Text>
        </View>
      )}

      {activeFamilyId && (
        <View style={styles.section}>
          <View style={styles.sectionHeader}>
            <Text style={styles.sectionTitle}>Gastos Recientes</Text>
            <Text style={styles.seeAll}>Ver todo</Text>
          </View>
          {recentExpenses.length === 0 ? (
            <Text style={styles.emptyLine}>Aun no hay gastos registrados.</Text>
          ) : (
            recentExpenses.map((expense) => (
              <View key={expense.id} style={styles.expenseRow}>
                <View style={styles.expenseIcon}>
                  <MaterialIcons name="receipt-long" size={18} color={colors.primary} />
                </View>
                <View style={styles.expenseInfo}>
                  <Text style={styles.expenseTitle}>{expense.description}</Text>
                  <Text style={styles.expenseMeta}>
                    {formatMXN(expense.amountMXN)} • {expense.status === 'settled' ? 'Liquidado' : 'Pendiente'}
                  </Text>
                </View>
                <View style={[styles.statusDot, expense.status === 'settled' ? styles.dotGreen : styles.dotOrange]} />
              </View>
            ))
          )}
        </View>
      )}
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  screen: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    padding: spacing.xl,
    paddingBottom: 40,
    gap: spacing.lg,
  },
  loadingContainer: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    backgroundColor: colors.background,
    gap: spacing.md,
  },
  loadingText: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingTop: spacing.sm,
  },
  greeting: {
    ...typography.labelMd,
    color: colors.onSurfaceVariant,
  },
  familyName: {
    ...typography.headlineH1,
    color: colors.onBackground,
  },
  avatarCircle: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: colors.surfaceContainer,
    alignItems: 'center',
    justifyContent: 'center',
  },
  avatarText: {
    ...typography.bodyBold,
    color: colors.primary,
  },
  subscriptionBanner: {
    backgroundColor: colors.primary,
    borderRadius: radius.md,
    padding: spacing.lg,
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
  },
  bannerTextWrap: {
    flex: 1,
    gap: 2,
  },
  bannerTitle: {
    ...typography.labelMd,
    color: colors.onPrimary,
  },
  bannerSub: {
    ...typography.caption,
    color: 'rgba(255,255,255,0.85)',
  },
  emptyCard: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.md,
    padding: spacing.xxl,
    alignItems: 'center',
    gap: spacing.md,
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
  childSelectorLabel: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
    marginBottom: spacing.sm,
    letterSpacing: 1.2,
  },
  childSelectorRow: {
    flexDirection: 'row',
    gap: spacing.lg,
    paddingRight: spacing.xl,
  },
  childChip: {
    alignItems: 'center',
    gap: spacing.xs,
    width: 76,
  },
  childAvatar: {
    width: 74,
    height: 74,
    borderRadius: 37,
    backgroundColor: colors.surfaceContainerLowest,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 2,
    borderColor: colors.outlineVariant,
  },
  childAvatarActive: {
    backgroundColor: colors.primary,
    borderColor: colors.primary,
    shadowColor: colors.primary,
    shadowOffset: { width: 0, height: 10 },
    shadowOpacity: 0.18,
    shadowRadius: 18,
    elevation: 6,
  },
  childAvatarText: {
    ...typography.headlineH2,
    color: colors.primary,
  },
  childChipName: {
    ...typography.labelMd,
    color: colors.onSurfaceVariant,
    textAlign: 'center',
  },
  childChipNameActive: {
    color: colors.primary,
    fontFamily: 'Inter_600SemiBold' as const,
  },
  actionsGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: spacing.md,
    justifyContent: 'space-between',
  },
  actionCard: {
    width: '47.5%',
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: 22,
    paddingVertical: spacing.xl,
    paddingHorizontal: spacing.lg,
    alignItems: 'center',
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    shadowColor: '#0b1c30',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.06,
    shadowRadius: 16,
    elevation: 3,
  },
  actionIcon: {
    width: 52,
    height: 52,
    borderRadius: 26,
    alignItems: 'center',
    justifyContent: 'center',
  },
  actionLabel: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  balanceHero: {
    backgroundColor: colors.primary,
    borderRadius: 28,
    padding: spacing.xl,
    shadowColor: colors.primary,
    shadowOffset: { width: 0, height: 14 },
    shadowOpacity: 0.22,
    shadowRadius: 24,
    elevation: 6,
  },
  balanceHeroLabel: {
    ...typography.labelMd,
    color: 'rgba(255,255,255,0.86)',
    marginBottom: spacing.sm,
  },
  balanceHeroAmount: {
    fontFamily: 'Inter_700Bold',
    fontSize: 42,
    lineHeight: 48,
    color: colors.onPrimary,
  },
  balanceHeroMeta: {
    ...typography.bodyBase,
    color: 'rgba(255,255,255,0.88)',
    marginTop: spacing.sm,
  },
  balanceHeroButton: {
    alignSelf: 'flex-start',
    marginTop: spacing.xl,
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: 20,
    paddingHorizontal: spacing.xl,
    paddingVertical: spacing.md,
  },
  balanceHeroButtonText: {
    ...typography.bodyBold,
    color: colors.primary,
  },
  iaBanner: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.md,
    padding: spacing.lg,
    flexDirection: 'row',
    alignItems: 'flex-start',
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  iaIconWrap: {
    width: 48,
    height: 48,
    borderRadius: 24,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
    flexShrink: 0,
  },
  iaText: { flex: 1, gap: spacing.xs },
  iaTitle: { ...typography.bodyBold, color: colors.onBackground },
  iaSub: { ...typography.labelSm, color: colors.onSurfaceVariant },
  iaLink: { ...typography.labelMd, color: colors.primary, marginTop: spacing.xs },
  seeAll: { ...typography.labelMd, color: colors.primary },
  eventIconWrap: {
    width: 36,
    height: 36,
    borderRadius: 18,
    alignItems: 'center',
    justifyContent: 'center',
  },
  locationRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 3,
  },
  section: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: 24,
    padding: spacing.lg,
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    shadowColor: '#0b1c30',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.05,
    shadowRadius: 18,
    elevation: 2,
  },
  sectionHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  sectionTitle: {
    ...typography.headlineH2,
    color: colors.onBackground,
  },
  sectionTotal: {
    ...typography.bodyBold,
    color: colors.secondary,
  },
  emptyLine: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
  },
  eventRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
  },
  eventDateBadge: {
    backgroundColor: colors.surfaceContainer,
    borderRadius: radius.sm,
    paddingHorizontal: spacing.sm,
    paddingVertical: spacing.xs,
    minWidth: 52,
    alignItems: 'center',
  },
  eventDateText: {
    ...typography.caption,
    color: colors.primary,
    fontFamily: 'Inter_600SemiBold',
  },
  eventInfo: {
    flex: 1,
    gap: 2,
  },
  eventTitle: {
    ...typography.labelMd,
    color: colors.onBackground,
  },
  eventMeta: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  statusDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  dotGreen: { backgroundColor: '#16a34a' },
  dotOrange: { backgroundColor: colors.statusPending },
  expenseRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
  },
  expenseIcon: {
    width: 36,
    height: 36,
    borderRadius: 18,
    backgroundColor: colors.surfaceContainerLow,
    alignItems: 'center',
    justifyContent: 'center',
  },
  expenseInfo: {
    flex: 1,
    gap: 2,
  },
  expenseTitle: {
    ...typography.labelMd,
    color: colors.onBackground,
  },
  expenseMeta: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  expenseAmount: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  membersRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: spacing.md,
  },
  memberChip: {
    alignItems: 'center',
    gap: spacing.xs,
    width: 64,
  },
  memberAvatar: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: colors.surfaceContainer,
    alignItems: 'center',
    justifyContent: 'center',
  },
  memberAvatarText: {
    ...typography.bodyBold,
    color: colors.primary,
  },
  memberName: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
    textAlign: 'center',
  },
  youBadge: {
    ...typography.caption,
    color: colors.primary,
    fontFamily: 'Inter_600SemiBold',
  },
});
