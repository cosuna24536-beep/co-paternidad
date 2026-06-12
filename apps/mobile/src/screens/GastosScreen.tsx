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
  createFamilyExpense,
  subscribeFamilyExpenses,
} from '../services/core/coreRepository';
import { subscribeChildProfiles } from '../services/family/familyRepository';
import type { ChildProfile } from '../domain/family';
import type { FamilyExpense } from '../domain/core';
import { EXPENSE_STATUS } from '../domain/core';
import { colors, spacing, radius, typography } from '../theme';

function formatMXN(amount: number) {
  return new Intl.NumberFormat('es-MX', {
    currency: 'MXN',
    style: 'currency',
    maximumFractionDigits: 2,
    minimumFractionDigits: 0,
  }).format(amount);
}

function expenseStatusLabel(status: FamilyExpense['status']) {
  const labels: Record<string, string> = {
    pending: 'Pendiente',
    settled: 'Liquidado',
    disputed: 'Disputado',
  };
  return labels[status] ?? status;
}

function expenseStatusColor(status: FamilyExpense['status']) {
  if (status === EXPENSE_STATUS.SETTLED) return '#16a34a';
  if (status === EXPENSE_STATUS.DISPUTED) return colors.error;
  return colors.statusPending;
}

function getCategoryIcon(description: string): 'school' | 'local-hospital' | 'checkroom' | 'receipt' {
  const d = description.toLowerCase();
  if (d.includes('escuela') || d.includes('educación') || d.includes('escolar') || d.includes('colegio')) return 'school';
  if (d.includes('médic') || d.includes('doctor') || d.includes('salud') || d.includes('farmacia')) return 'local-hospital';
  if (d.includes('ropa') || d.includes('zapatos') || d.includes('uniforme')) return 'checkroom';
  return 'receipt';
}

function getCategoryBg(description: string) {
  const d = description.toLowerCase();
  if (d.includes('escuela') || d.includes('educación') || d.includes('escolar') || d.includes('colegio')) return colors.categoryEducation;
  if (d.includes('médic') || d.includes('doctor') || d.includes('salud') || d.includes('farmacia')) return colors.categoryHealth;
  if (d.includes('ropa') || d.includes('zapatos') || d.includes('uniforme')) return colors.categoryClothing;
  return colors.surfaceContainerLow;
}

export function GastosScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const [user, setUser] = useState<AppUser | null>(null);
  const [familyExpenses, setFamilyExpenses] = useState<FamilyExpense[]>([]);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [selectedChild, setSelectedChild] = useState<'all' | string>('all');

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
      setFamilyExpenses([]);
      setChildProfiles([]);
      return;
    }
    const unsub1 = subscribeFamilyExpenses(activeFamilyId, setFamilyExpenses, () => {});
    const unsub2 = subscribeChildProfiles(activeFamilyId, setChildProfiles, () => {});
    return () => { unsub1(); unsub2(); };
  }, [activeFamilyId, apiState.configured]);

  const totalPending = useMemo(
    () =>
      familyExpenses
        .filter((e) => e.status === EXPENSE_STATUS.PENDING)
        .reduce((sum, e) => sum + e.amountMXN, 0),
    [familyExpenses]
  );

  const totalAll = useMemo(
    () => familyExpenses.reduce((sum, e) => sum + e.amountMXN, 0),
    [familyExpenses]
  );
  const visibleExpenses = familyExpenses.filter((expense) =>
    selectedChild === 'all' ? true : expense.childId === selectedChild
  );

  function childName(childId: string) {
    return childProfiles.find((c) => c.id === childId)?.displayName ?? '—';
  }

  async function handleQuickAddExpense() {
    if (!user || !activeFamilyId || !hasEssentialAccess) {
      setStatusMessage('Se requiere sesión, familia y acceso Esencial.');
      return;
    }
    const activeChild = childProfiles.find((c) => c.isActive);
    if (!activeChild) {
      setStatusMessage('No hay perfiles de hijos activos.');
      return;
    }
    try {
      setIsLoading(true);
      setStatusMessage('Creando gasto...');
      await createFamilyExpense({
        familyId: activeFamilyId,
        childId: activeChild.id,
        description: 'Gasto nuevo',
        amountMXN: 0,
      });
      setStatusMessage('Gasto creado. Edita el monto y descripción.');
    } catch (e) {
      setStatusMessage(e instanceof Error ? e.message : 'Error al crear gasto.');
    } finally {
      setIsLoading(false);
    }
  }

  return (
    <View style={styles.screen}>
      <ScrollView contentContainerStyle={styles.content}>
        {activeFamilyId && childProfiles.length > 0 && (
          <ScrollView horizontal showsHorizontalScrollIndicator={false}>
            <View style={styles.filterRow}>
              <FilterChip label="Todos" active={selectedChild === 'all'} onPress={() => setSelectedChild('all')} />
              {childProfiles.filter((child) => child.isActive).map((child) => (
                <FilterChip
                  key={child.id}
                  label={child.displayName.split(' ')[0]}
                  active={selectedChild === child.id}
                  onPress={() => setSelectedChild(child.id)}
                />
              ))}
            </View>
          </ScrollView>
        )}

        {/* Balance header */}
        <View style={styles.balanceCard}>
          <Text style={styles.balanceLabel}>Total registrado</Text>
          <Text style={styles.balanceAmount}>{formatMXN(totalAll)}</Text>
          <View style={styles.balanceRow}>
            <View style={styles.balanceStat}>
              <Text style={styles.balanceStatValue}>{formatMXN(totalPending)}</Text>
              <Text style={styles.balanceStatLabel}>Pendiente</Text>
            </View>
            <View style={styles.balanceDivider} />
            <View style={styles.balanceStat}>
              <Text style={styles.balanceStatValue}>{familyExpenses.length}</Text>
              <Text style={styles.balanceStatLabel}>Registros</Text>
            </View>
          </View>
        </View>

        {/* Access warnings */}
        {!activeFamilyId && (
          <View style={styles.warningCard}>
            <MaterialIcons name="info-outline" size={20} color={colors.statusPending} />
            <Text style={styles.warningText}>
              Ve a la pestaña Familia para unirte o crear una familia.
            </Text>
          </View>
        )}

        {activeFamilyId && !hasEssentialAccess && (
          <View style={styles.warningCard}>
            <MaterialIcons name="lock-outline" size={20} color={colors.statusPending} />
            <Text style={styles.warningText}>
              Activa tu suscripción Esencial para gestionar gastos.
            </Text>
          </View>
        )}

        {statusMessage && (
          <View style={styles.messageCard}>
            <Text style={styles.messageText}>{statusMessage}</Text>
          </View>
        )}

        {/* Expenses list */}
        {isLoading ? (
          <ActivityIndicator color={colors.primary} style={{ marginTop: spacing.xl }} />
        ) : visibleExpenses.length === 0 ? (
          <View style={styles.emptyCard}>
            <MaterialIcons name="account-balance-wallet" size={48} color={colors.outline} />
            <Text style={styles.emptyTitle}>Sin gastos registrados</Text>
            <Text style={styles.emptySubtitle}>
              Toca el botón + para registrar el primer gasto familiar.
            </Text>
          </View>
        ) : (
          <View style={styles.list}>
            {visibleExpenses.map((expense) => (
              <View key={expense.id} style={styles.expenseCard}>
                <View style={[styles.expenseIconWrap, { backgroundColor: getCategoryBg(expense.description) }]}>
                  <MaterialIcons
                    name={getCategoryIcon(expense.description)}
                    size={22}
                    color={colors.primary}
                  />
                </View>
                <View style={styles.expenseBody}>
                  <Text style={styles.expenseTitle}>{expense.description}</Text>
                  <Text style={styles.expenseMeta}>
                    {childName(expense.childId)}
                  </Text>
                </View>
                <View style={styles.expenseRight}>
                  <Text style={styles.expenseAmount}>{formatMXN(expense.amountMXN)}</Text>
                  <View
                    style={[
                      styles.statusChip,
                      { backgroundColor: `${expenseStatusColor(expense.status)}1a` },
                    ]}
                  >
                    <Text
                      style={[
                        styles.statusChipText,
                        { color: expenseStatusColor(expense.status) },
                      ]}
                    >
                      {expenseStatusLabel(expense.status)}
                    </Text>
                  </View>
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
          onPress={handleQuickAddExpense}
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
  filterRow: {
    flexDirection: 'row',
    gap: spacing.sm,
    paddingRight: spacing.xl,
  },
  balanceCard: {
    backgroundColor: colors.primary,
    borderRadius: 28,
    padding: spacing.xl,
    gap: spacing.md,
    shadowColor: colors.primary,
    shadowOffset: { width: 0, height: 14 },
    shadowOpacity: 0.22,
    shadowRadius: 22,
    elevation: 6,
  },
  balanceLabel: {
    ...typography.labelMd,
    color: 'rgba(255,255,255,0.8)',
  },
  balanceAmount: {
    fontFamily: 'Inter_700Bold',
    fontSize: 44,
    lineHeight: 50,
    color: colors.onPrimary,
  },
  balanceRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.lg,
    marginTop: spacing.xs,
  },
  balanceStat: {
    gap: 2,
  },
  balanceStatValue: {
    ...typography.bodyBold,
    color: colors.onPrimary,
  },
  balanceStatLabel: {
    ...typography.caption,
    color: 'rgba(255,255,255,0.7)',
  },
  balanceDivider: {
    width: 1,
    height: 32,
    backgroundColor: 'rgba(255,255,255,0.3)',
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
  list: {
    gap: spacing.md,
  },
  expenseCard: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: 24,
    padding: spacing.lg,
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    shadowColor: '#0b1c30',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.05,
    shadowRadius: 16,
    elevation: 2,
  },
  expenseIconWrap: {
    width: 50,
    height: 50,
    borderRadius: 18,
    alignItems: 'center',
    justifyContent: 'center',
  },
  expenseBody: {
    flex: 1,
    gap: 3,
  },
  expenseTitle: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  expenseMeta: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  expenseRight: {
    alignItems: 'flex-end',
    gap: spacing.xs,
  },
  expenseAmount: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  statusChip: {
    borderRadius: radius.full,
    paddingHorizontal: spacing.sm,
    paddingVertical: 2,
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

function FilterChip({ label, active, onPress }: { label: string; active: boolean; onPress: () => void }) {
  return (
    <TouchableOpacity
      style={{
        paddingHorizontal: spacing.xl,
        paddingVertical: spacing.md,
        borderRadius: radius.full,
        backgroundColor: active ? colors.primary : colors.surfaceContainerLowest,
        borderWidth: 1,
        borderColor: active ? colors.primary : colors.outlineVariant
      }}
      onPress={onPress}
    >
      <Text style={{ ...typography.labelMd, color: active ? colors.onPrimary : colors.onSurfaceVariant }}>{label}</Text>
    </TouchableOpacity>
  );
}
