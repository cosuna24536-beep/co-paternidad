import { useEffect, useMemo, useState } from 'react';
import { ScrollView, StyleSheet, Text, TouchableOpacity, View } from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import { getApiSetupState } from '../config/api';
import { useActiveFamily } from '../hooks/useActiveFamily';
import { useFamilySubscription } from '../hooks/useFamilySubscription';
import { subscribeToAuthState, type AppUser } from '../services/auth/emailAuth';
import { subscribeChildProfiles } from '../services/family/familyRepository';
import type { ChildProfile } from '../domain/family';
import { colors, spacing, radius, typography } from '../theme';

type ChildFilter = 'all' | string;

const DEMO_TASKS = [
  {
    id: 'task-1',
    childKey: 'sofia',
    title: 'Renovar pasaporte',
    category: 'Tramites',
    priority: 'Alta Prioridad',
    dueLabel: '15 Oct, 2023',
    assignee: 'Papa',
    completed: false
  },
  {
    id: 'task-2',
    childKey: 'sofia',
    title: 'Comprar utiles escolares',
    category: 'Escuela',
    priority: 'Media',
    dueLabel: '20 Oct, 2023',
    assignee: 'Mama',
    completed: false
  },
  {
    id: 'task-3',
    childKey: 'mateo',
    title: 'Agendar dentista',
    category: 'Salud',
    priority: 'Baja',
    dueLabel: '25 Oct, 2023',
    assignee: 'Papa',
    completed: false
  },
  {
    id: 'task-4',
    childKey: 'mateo',
    title: 'Inscripcion natacion',
    category: 'Deporte',
    priority: 'Completa',
    dueLabel: 'Completada',
    assignee: 'Mama',
    completed: true
  }
];

export function TareasScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const [user, setUser] = useState<AppUser | null>(null);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [childFilter, setChildFilter] = useState<ChildFilter>('all');

  const { activeFamilyId } = useActiveFamily({
    apiConfigured: apiState.configured,
    userId: user?.uid ?? null
  });

  const { hasEssentialAccess } = useFamilySubscription({
    familyId: activeFamilyId,
    apiConfigured: apiState.configured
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

  const activeChildren = childProfiles.filter((child) => child.isActive);
  const visibleTasks = useMemo(() => {
    if (childFilter === 'all') return DEMO_TASKS;
    const selected = activeChildren.find((child) => child.id === childFilter);
    if (!selected) return [];
    const childKey = selected.displayName.toLowerCase().includes('mate') ? 'mateo' : 'sofia';
    return DEMO_TASKS.filter((task) => task.childKey === childKey);
  }, [activeChildren, childFilter]);

  const pendingTasks = visibleTasks.filter((task) => !task.completed);
  const completedTasks = visibleTasks.filter((task) => task.completed);

  return (
    <View style={styles.screen}>
      <ScrollView contentContainerStyle={styles.content}>
        {activeFamilyId && activeChildren.length > 0 && (
          <View>
            <Text style={styles.filterLabel}>FILTRAR POR</Text>
            <ScrollView horizontal showsHorizontalScrollIndicator={false}>
              <View style={styles.filterRow}>
                <FilterChip label="Ambos" active={childFilter === 'all'} onPress={() => setChildFilter('all')} />
                {activeChildren.map((child) => (
                  <FilterChip
                    key={child.id}
                    label={child.displayName.split(' ')[0]}
                    active={childFilter === child.id}
                    onPress={() => setChildFilter(child.id)}
                  />
                ))}
              </View>
            </ScrollView>
          </View>
        )}

        {!activeFamilyId && (
          <View style={styles.emptyCard}>
            <MaterialIcons name="people" size={48} color={colors.outline} />
            <Text style={styles.emptyTitle}>Sin familia activa</Text>
            <Text style={styles.emptySubtitle}>Ve a la pestaña Perfil para crear o unirte a una familia.</Text>
          </View>
        )}

        {activeFamilyId && !hasEssentialAccess && (
          <View style={styles.lockCard}>
            <MaterialIcons name="lock-outline" size={20} color={colors.statusPending} />
            <Text style={styles.lockText}>Activa tu suscripción Esencial para usar tareas.</Text>
          </View>
        )}

        {activeFamilyId && hasEssentialAccess && (
          <>
            <View style={styles.sectionHeader}>
              <Text style={styles.sectionTitle}>Pendientes</Text>
              <View style={styles.countBadge}>
                <Text style={styles.countText}>{pendingTasks.length}</Text>
              </View>
            </View>

            {pendingTasks.map((task) => (
              <View key={task.id} style={styles.taskCard}>
                <View style={styles.taskCardTop}>
                  <View style={styles.checkbox} />
                  <View style={styles.taskBody}>
                    <Text style={styles.taskTitle}>{task.title}</Text>
                    <View style={styles.taskBadgeRow}>
                      <View style={[styles.categoryBadge, categoryBadgeStyle(task.category)]}>
                        <Text style={[styles.categoryBadgeText, categoryBadgeTextStyle(task.category)]}>{task.category}</Text>
                      </View>
                      <View style={[styles.priorityBadge, priorityBadgeStyle(task.priority)]}>
                        <Text style={[styles.priorityBadgeText, priorityBadgeTextStyle(task.priority)]}>{task.priority}</Text>
                      </View>
                    </View>
                    <View style={styles.metaDivider} />
                    <View style={styles.taskMetaRow}>
                      <MaterialIcons name="calendar-month" size={18} color={colors.onSurfaceVariant} />
                      <Text style={styles.taskMetaText}>Vence: {task.dueLabel}</Text>
                    </View>
                    <View style={styles.taskMetaRow}>
                      <MaterialIcons name="person-outline" size={18} color={colors.onSurfaceVariant} />
                      <Text style={styles.taskMetaText}>Asignado a: {task.assignee}</Text>
                    </View>
                  </View>
                </View>
              </View>
            ))}

            <View style={[styles.sectionHeader, { marginTop: spacing.md }]}>
              <Text style={[styles.sectionTitle, { color: colors.outline }]}>Completadas</Text>
              <View style={[styles.countBadge, { backgroundColor: colors.surfaceContainerLow }]}>
                <Text style={[styles.countText, { color: colors.onSurfaceVariant }]}>{completedTasks.length}</Text>
              </View>
            </View>

            {completedTasks.map((task) => (
              <View key={task.id} style={styles.completedCard}>
                <MaterialIcons name="check-circle-outline" size={30} color={colors.outline} />
                <View style={{ flex: 1 }}>
                  <Text style={styles.completedTitle}>{task.title}</Text>
                  <View style={styles.completedBadge}>
                    <Text style={styles.completedBadgeText}>{task.category}</Text>
                  </View>
                </View>
              </View>
            ))}
          </>
        )}
      </ScrollView>

      {activeFamilyId && hasEssentialAccess && (
        <TouchableOpacity style={styles.fab}>
          <MaterialIcons name="add" size={30} color={colors.onPrimary} />
        </TouchableOpacity>
      )}
    </View>
  );
}

function FilterChip({ label, active, onPress }: { label: string; active: boolean; onPress: () => void }) {
  return (
    <TouchableOpacity style={[styles.chip, active && styles.chipActive]} onPress={onPress}>
      <Text style={[styles.chipText, active && styles.chipTextActive]}>{label}</Text>
    </TouchableOpacity>
  );
}

const styles = StyleSheet.create({
  screen: { flex: 1, backgroundColor: colors.background },
  content: { padding: spacing.xl, paddingBottom: 100, gap: spacing.lg },
  filterLabel: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
    marginBottom: spacing.sm,
    letterSpacing: 1.2
  },
  filterRow: { flexDirection: 'row', gap: spacing.sm, paddingRight: spacing.xl },
  chip: {
    paddingHorizontal: spacing.xl,
    paddingVertical: spacing.md,
    borderRadius: radius.full,
    backgroundColor: colors.surfaceContainerLowest,
    borderWidth: 1,
    borderColor: colors.outlineVariant
  },
  chipActive: { backgroundColor: colors.primary, borderColor: colors.primary },
  chipText: { ...typography.labelMd, color: colors.onSurfaceVariant },
  chipTextActive: { color: colors.onPrimary },
  sectionHeader: { flexDirection: 'row', alignItems: 'center', gap: spacing.sm },
  sectionTitle: { ...typography.headlineH1, color: colors.onBackground },
  countBadge: {
    backgroundColor: colors.primary,
    borderRadius: radius.full,
    minWidth: 28,
    height: 28,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: spacing.sm
  },
  countText: { ...typography.caption, color: colors.onPrimary, fontFamily: 'Inter_700Bold' as const },
  emptyCard: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: 24,
    padding: spacing.xxl,
    alignItems: 'center',
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant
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
    borderColor: '#fed7aa'
  },
  lockText: { ...typography.labelSm, color: colors.statusPending, flex: 1 },
  taskCard: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: 24,
    padding: spacing.xl,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    shadowColor: '#0b1c30',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.05,
    shadowRadius: 16,
    elevation: 2
  },
  taskCardTop: {
    flexDirection: 'row',
    gap: spacing.md
  },
  checkbox: {
    width: 34,
    height: 34,
    borderRadius: 10,
    borderWidth: 2,
    borderColor: colors.outline,
    marginTop: 2
  },
  taskBody: {
    flex: 1
  },
  taskTitle: {
    ...typography.headlineH2,
    color: colors.onBackground
  },
  taskBadgeRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: spacing.sm,
    marginTop: spacing.md
  },
  categoryBadge: {
    borderRadius: radius.full,
    paddingHorizontal: spacing.md,
    paddingVertical: 8
  },
  categoryBadgeText: {
    ...typography.labelMd
  },
  priorityBadge: {
    borderRadius: 14,
    paddingHorizontal: spacing.md,
    paddingVertical: 8
  },
  priorityBadgeText: {
    ...typography.labelMd
  },
  metaDivider: {
    height: 1,
    backgroundColor: colors.outlineVariant,
    marginVertical: spacing.lg
  },
  taskMetaRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.sm,
    marginBottom: spacing.sm
  },
  taskMetaText: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant
  },
  completedCard: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: 24,
    padding: spacing.xl,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md
  },
  completedTitle: {
    ...typography.headlineH2,
    color: colors.outline,
    textDecorationLine: 'line-through'
  },
  completedBadge: {
    alignSelf: 'flex-start',
    marginTop: spacing.md,
    borderRadius: 14,
    backgroundColor: colors.surfaceContainerLow,
    paddingHorizontal: spacing.md,
    paddingVertical: 8
  },
  completedBadgeText: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant
  },
  fab: {
    position: 'absolute',
    bottom: 24,
    right: 24,
    width: 64,
    height: 64,
    borderRadius: 32,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
    elevation: 6,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 3 },
    shadowOpacity: 0.2,
    shadowRadius: 6
  }
});

function categoryBadgeStyle(category: string) {
  if (category === 'Tramites' || category === 'Escuela') return { backgroundColor: '#dbeafe' };
  if (category === 'Salud') return { backgroundColor: '#fee2e2' };
  return { backgroundColor: colors.surfaceContainerLow };
}

function categoryBadgeTextStyle(category: string) {
  if (category === 'Tramites' || category === 'Escuela') return { color: colors.primary };
  if (category === 'Salud') return { color: '#b91c1c' };
  return { color: colors.onSurfaceVariant };
}

function priorityBadgeStyle(priority: string) {
  if (priority === 'Alta Prioridad') return { backgroundColor: '#fee2e2' };
  if (priority === 'Media') return { backgroundColor: '#fef3c7' };
  return { backgroundColor: '#dbeafe' };
}

function priorityBadgeTextStyle(priority: string) {
  if (priority === 'Alta Prioridad') return { color: '#b91c1c' };
  if (priority === 'Media') return { color: '#92400e' };
  return { color: colors.primary };
}
