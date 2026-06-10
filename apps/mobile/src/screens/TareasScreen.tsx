import { useMemo, useState } from 'react';
import {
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
import { subscribeToAuthState, type AppUser } from '../services/auth/emailAuth';
import { subscribeChildProfiles } from '../services/family/familyRepository';
import type { ChildProfile } from '../domain/family';
import { colors, spacing, radius, typography } from '../theme';
import { useEffect } from 'react';

type ChildFilter = 'all' | string;

export function TareasScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const [user, setUser] = useState<AppUser | null>(null);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [childFilter, setChildFilter] = useState<ChildFilter>('all');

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
      setChildProfiles([]);
      return;
    }
    return subscribeChildProfiles(activeFamilyId, setChildProfiles, () => {});
  }, [activeFamilyId, apiState.configured]);

  const activeChildren = childProfiles.filter((c) => c.isActive);

  return (
    <View style={styles.screen}>
      <ScrollView contentContainerStyle={styles.content}>
        {activeFamilyId && activeChildren.length > 0 && (
          <View>
            <Text style={styles.filterLabel}>FILTRAR POR</Text>
            <ScrollView horizontal showsHorizontalScrollIndicator={false}>
              <View style={styles.filterRow}>
                <TouchableOpacity
                  style={[styles.chip, childFilter === 'all' && styles.chipActive]}
                  onPress={() => setChildFilter('all')}
                >
                  <Text style={[styles.chipText, childFilter === 'all' && styles.chipTextActive]}>
                    Ambos
                  </Text>
                </TouchableOpacity>
                {activeChildren.map((child) => (
                  <TouchableOpacity
                    key={child.id}
                    style={[styles.chip, childFilter === child.id && styles.chipActive]}
                    onPress={() => setChildFilter(child.id)}
                  >
                    <Text style={[styles.chipText, childFilter === child.id && styles.chipTextActive]}>
                      {child.displayName.split(' ')[0]}
                    </Text>
                  </TouchableOpacity>
                ))}
              </View>
            </ScrollView>
          </View>
        )}

        {!activeFamilyId && (
          <View style={styles.emptyCard}>
            <MaterialIcons name="people" size={48} color={colors.outline} />
            <Text style={styles.emptyTitle}>Sin familia activa</Text>
            <Text style={styles.emptySubtitle}>
              Ve a la pestaña Perfil para crear o unirte a una familia.
            </Text>
          </View>
        )}

        {activeFamilyId && !hasEssentialAccess && (
          <View style={styles.lockCard}>
            <MaterialIcons name="lock-outline" size={20} color={colors.statusPending} />
            <Text style={styles.lockText}>
              Activa tu suscripción Esencial para usar tareas.
            </Text>
          </View>
        )}

        {activeFamilyId && hasEssentialAccess && (
          <>
            <View style={styles.sectionHeader}>
              <Text style={styles.sectionTitle}>Pendientes</Text>
              <View style={styles.countBadge}>
                <Text style={styles.countText}>0</Text>
              </View>
            </View>

            <View style={styles.emptyCard}>
              <MaterialIcons name="check-circle-outline" size={48} color={colors.outline} />
              <Text style={styles.emptyTitle}>Sin tareas pendientes</Text>
              <Text style={styles.emptySubtitle}>
                Toca el botón + para agregar una tarea familiar.
              </Text>
            </View>

            <View style={[styles.sectionHeader, { marginTop: spacing.md }]}>
              <Text style={styles.sectionTitle}>Completadas</Text>
              <View style={[styles.countBadge, { backgroundColor: colors.surfaceContainerLow }]}>
                <Text style={[styles.countText, { color: colors.onSurfaceVariant }]}>0</Text>
              </View>
            </View>
          </>
        )}
      </ScrollView>

      {activeFamilyId && hasEssentialAccess && (
        <TouchableOpacity style={styles.fab} disabled>
          <MaterialIcons name="add" size={28} color={colors.onPrimary} />
        </TouchableOpacity>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.background },
  content: { padding: spacing.xl, paddingBottom: 90, gap: spacing.lg },
  filterLabel: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
    marginBottom: spacing.sm,
    letterSpacing: 0.5,
  },
  filterRow: { flexDirection: 'row', gap: spacing.sm, paddingRight: spacing.xl },
  chip: {
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.sm,
    borderRadius: radius.full,
    backgroundColor: colors.surfaceContainerLowest,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  chipActive: { backgroundColor: colors.primary, borderColor: colors.primary },
  chipText: { ...typography.labelMd, color: colors.onSurfaceVariant },
  chipTextActive: { color: colors.onPrimary },
  sectionHeader: { flexDirection: 'row', alignItems: 'center', gap: spacing.sm },
  sectionTitle: { ...typography.headlineH2, color: colors.onBackground },
  countBadge: {
    backgroundColor: colors.primary,
    borderRadius: radius.full,
    minWidth: 24,
    height: 24,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: spacing.sm,
  },
  countText: { ...typography.caption, color: colors.onPrimary, fontFamily: 'Inter_700Bold' as const },
  emptyCard: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.md,
    padding: spacing.xxl,
    alignItems: 'center',
    gap: spacing.md,
  },
  emptyTitle: { ...typography.headlineH2, color: colors.onBackground },
  emptySubtitle: { ...typography.bodyBase, color: colors.onSurfaceVariant, textAlign: 'center' },
  lockCard: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.sm,
    backgroundColor: '#fff7ed',
    borderRadius: radius.md,
    padding: spacing.lg,
    borderWidth: 1,
    borderColor: '#fed7aa',
  },
  lockText: { ...typography.labelSm, color: colors.statusPending, flex: 1 },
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
