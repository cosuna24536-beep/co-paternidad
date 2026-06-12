import { useEffect, useMemo, useState } from 'react';
import {
  Alert,
  ScrollView,
  StyleSheet,
  Switch,
  Text,
  TouchableOpacity,
  View,
} from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import { useActiveFamily } from '../hooks/useActiveFamily';
import { useFamilySubscription } from '../hooks/useFamilySubscription';
import { getApiSetupState } from '../config/api';
import {
  signOutCurrentUser,
  subscribeToAuthState,
  type AppUser,
} from '../services/auth/emailAuth';
import { subscribeChildProfiles } from '../services/family/familyRepository';
import { getSubscriptionPlan } from '../domain/subscriptions';
import type { ChildProfile } from '../domain/family';
import { colors, typography, spacing, radius } from '../theme';
import { FamiliaScreen } from './FamiliaScreen';

export function PerfilScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const [user, setUser] = useState<AppUser | null>(null);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [pushEnabled, setPushEnabled] = useState(true);
  const [emailEnabled, setEmailEnabled] = useState(false);
  const [showFamilyMgmt, setShowFamilyMgmt] = useState(false);

  const { activeFamilyId } = useActiveFamily({
    apiConfigured: apiState.configured,
    userId: user?.uid ?? null,
  });

  const { subscription } = useFamilySubscription({
    familyId: activeFamilyId,
    apiConfigured: apiState.configured,
  });

  const plan = subscription ? getSubscriptionPlan(subscription.planId) : null;
  const isPremium = plan !== null;

  useEffect(() => {
    const unsub = subscribeToAuthState(setUser);
    return () => unsub();
  }, []);

  useEffect(() => {
    if (!activeFamilyId) {
      setChildProfiles([]);
      return;
    }
    const unsub = subscribeChildProfiles(activeFamilyId, setChildProfiles, () => {});
    return () => unsub();
  }, [activeFamilyId]);

  function handleSignOut() {
    Alert.alert('Cerrar Sesión', '¿Estás seguro de que quieres salir?', [
      { text: 'Cancelar', style: 'cancel' },
      { text: 'Cerrar Sesión', style: 'destructive', onPress: () => signOutCurrentUser() },
    ]);
  }

  if (showFamilyMgmt) {
    return (
      <View style={{ flex: 1 }}>
        <View style={styles.backBar}>
          <TouchableOpacity onPress={() => setShowFamilyMgmt(false)} style={styles.backBtn}>
            <MaterialIcons name="arrow-back" size={22} color={colors.primary} />
            <Text style={styles.backText}>Mi Perfil</Text>
          </TouchableOpacity>
        </View>
        <FamiliaScreen />
      </View>
    );
  }

  const displayName = user?.displayName ?? user?.email?.split('@')[0] ?? 'Usuario';
  const email = user?.email ?? '';

  return (
    <ScrollView style={styles.container} contentContainerStyle={styles.content} showsVerticalScrollIndicator={false}>
      {/* Profile header */}
      <View style={styles.profileCard}>
        <View style={styles.avatarWrap}>
          <View style={styles.avatar}>
            <Text style={styles.avatarInitial}>{displayName.charAt(0).toUpperCase()}</Text>
          </View>
          <View style={styles.avatarEditBadge}>
            <MaterialIcons name="edit" size={12} color="#ffffff" />
          </View>
        </View>
        <Text style={styles.profileName}>{displayName}</Text>
        {!!email && <Text style={styles.profileEmail}>{email}</Text>}
        {isPremium && (
          <View style={styles.planBadge}>
            <MaterialIcons name="verified" size={12} color={colors.primary} />
            <Text style={styles.planBadgeText}>PLAN PREMIUM</Text>
          </View>
        )}
      </View>

      {/* Mis Hijos */}
      <View style={styles.section}>
        <View style={styles.sectionHeader}>
          <View style={styles.sectionTitleRow}>
            <MaterialIcons name="group" size={18} color={colors.onBackground} />
            <Text style={styles.sectionTitle}>Mis Hijos</Text>
          </View>
          <TouchableOpacity onPress={() => setShowFamilyMgmt(true)} style={styles.addBtn}>
            <MaterialIcons name="add-circle-outline" size={16} color={colors.primary} />
            <Text style={styles.addBtnText}>Añadir</Text>
          </TouchableOpacity>
        </View>

        {childProfiles.length === 0 ? (
          <TouchableOpacity style={styles.emptyChildren} onPress={() => setShowFamilyMgmt(true)}>
            <MaterialIcons name="child-care" size={32} color={colors.outlineVariant} />
            <Text style={styles.emptyChildrenText}>Agrega el perfil de tu hijo/a</Text>
          </TouchableOpacity>
        ) : (
          childProfiles.map((child, i) => {
            const age = child.birthDate
              ? new Date().getFullYear() - new Date(child.birthDate + 'T00:00:00').getFullYear()
              : null;
            return (
              <TouchableOpacity
                key={child.id}
                style={[styles.childRow, i > 0 && styles.rowBorder]}
                onPress={() => setShowFamilyMgmt(true)}
              >
                <View style={styles.childAvatar}>
                  <MaterialIcons name="child-care" size={20} color={colors.primary} />
                </View>
                <View style={styles.childInfo}>
                  <Text style={styles.childName}>{child.displayName}</Text>
                  {age !== null && <Text style={styles.childDetail}>{age} años</Text>}
                </View>
                <MaterialIcons name="chevron-right" size={20} color={colors.outline} />
              </TouchableOpacity>
            );
          })
        )}
      </View>

      {/* Soporte & Legal */}
      <View style={styles.section}>
        <View style={styles.sectionHeader}>
          <View style={styles.sectionTitleRow}>
            <MaterialIcons name="help-outline" size={18} color={colors.onBackground} />
            <Text style={styles.sectionTitle}>Soporte & Legal</Text>
          </View>
        </View>
        <SettingsRow iconName="open-in-new" label="Centro de Ayuda" onPress={() => setShowFamilyMgmt(true)} />
        <SettingsRow iconName="chevron-right" label="Términos de Servicio" onPress={() => setShowFamilyMgmt(true)} />
        <SettingsRow iconName="chevron-right" label="Política de Privacidad" onPress={() => setShowFamilyMgmt(true)} isLast />
      </View>

      {/* Ajustes de Cuenta */}
      <View style={styles.section}>
        <View style={styles.sectionHeader}>
          <View style={styles.sectionTitleRow}>
            <MaterialIcons name="manage-accounts" size={18} color={colors.onBackground} />
            <Text style={styles.sectionTitle}>Ajustes de Cuenta</Text>
          </View>
        </View>
        <SettingsRow
          iconName="chevron-right"
          label="Información Personal"
          sub="Nombre, Correo, Teléfono"
          onPress={() => setShowFamilyMgmt(true)}
        />
        <SettingsRow
          iconName="chevron-right"
          label="Seguridad"
          sub="Contraseña y 2FA"
          onPress={() => setShowFamilyMgmt(true)}
        />
        <SettingsRow
          iconName="chevron-right"
          label="Plan de Suscripción"
          sub="Gestionar pagos y beneficios"
          onPress={() => setShowFamilyMgmt(true)}
          isLast
        />
      </View>

      {/* Preferencias */}
      <View style={styles.section}>
        <View style={styles.sectionHeader}>
          <View style={styles.sectionTitleRow}>
            <MaterialIcons name="settings" size={18} color={colors.onBackground} />
            <Text style={styles.sectionTitle}>Preferencias</Text>
          </View>
        </View>
        <View style={styles.prefRow}>
          <MaterialIcons name="notifications" size={18} color={colors.onSurfaceVariant} style={styles.prefIcon} />
          <Text style={styles.prefLabel}>Notificaciones Push</Text>
          <Switch
            value={pushEnabled}
            onValueChange={setPushEnabled}
            trackColor={{ false: colors.outlineVariant, true: colors.primary }}
            thumbColor="#ffffff"
          />
        </View>
        <View style={[styles.prefRow, styles.rowBorder]}>
          <MaterialIcons name="email" size={18} color={colors.onSurfaceVariant} style={styles.prefIcon} />
          <Text style={styles.prefLabel}>Notificaciones por Email</Text>
          <Switch
            value={emailEnabled}
            onValueChange={setEmailEnabled}
            trackColor={{ false: colors.outlineVariant, true: colors.primary }}
            thumbColor="#ffffff"
          />
        </View>
        <View style={[styles.prefRow, styles.rowBorder]}>
          <MaterialIcons name="dark-mode" size={18} color={colors.onSurfaceVariant} style={styles.prefIcon} />
          <Text style={styles.prefLabel}>Modo Oscuro</Text>
          <View style={styles.alternarBadge}>
            <Text style={styles.alternarText}>Alternar</Text>
          </View>
        </View>
      </View>

      {/* Sign out */}
      <TouchableOpacity style={styles.signOutBtn} onPress={handleSignOut}>
        <MaterialIcons name="logout" size={18} color={colors.error} />
        <Text style={styles.signOutText}>Cerrar Sesión</Text>
      </TouchableOpacity>

      <Text style={styles.versionText}>Versión 1.0.0 (Build 4)</Text>
    </ScrollView>
  );
}

interface SettingsRowProps {
  iconName: string;
  label: string;
  sub?: string;
  onPress: () => void;
  isLast?: boolean;
}

function SettingsRow({ label, sub, onPress, isLast }: SettingsRowProps) {
  return (
    <TouchableOpacity style={[styles.settingsRow, !isLast && styles.rowBorder]} onPress={onPress}>
      <View style={styles.settingsRowIcon}>
        <MaterialIcons name={iconForRow(label)} size={16} color={colors.primary} />
      </View>
      <View style={styles.settingsRowText}>
        <Text style={styles.settingsRowLabel}>{label}</Text>
        {sub && <Text style={styles.settingsRowSub}>{sub}</Text>}
      </View>
      <MaterialIcons name="chevron-right" size={18} color={colors.outline} />
    </TouchableOpacity>
  );
}

function iconForRow(label: string) {
  if (label.includes('Ayuda')) return 'open-in-new';
  if (label.includes('Términos') || label.includes('Privacidad')) return 'description';
  if (label.includes('Personal')) return 'person-outline';
  if (label.includes('Seguridad')) return 'shield';
  if (label.includes('Suscripción')) return 'credit-card';
  return 'chevron-right';
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.background,
  },
  content: {
    paddingHorizontal: spacing.lg,
    paddingTop: spacing.lg,
    paddingBottom: 40,
    gap: spacing.md,
  },
  backBar: {
    backgroundColor: '#ffffff',
    borderBottomWidth: 1,
    borderBottomColor: colors.outlineVariant,
    paddingHorizontal: spacing.lg,
    paddingTop: spacing.lg,
    paddingBottom: spacing.md,
  },
  backBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.sm,
  },
  backText: {
    ...typography.bodyBold,
    color: colors.primary,
  },
  profileCard: {
    alignItems: 'center',
    backgroundColor: '#ffffff',
    paddingVertical: spacing.xxl,
    paddingHorizontal: spacing.xl,
    borderRadius: 28,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    shadowColor: '#0b1c30',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.05,
    shadowRadius: 18,
    elevation: 2,
  },
  avatarWrap: {
    marginBottom: spacing.md,
  },
  avatar: {
    width: 80,
    height: 80,
    borderRadius: 40,
    backgroundColor: colors.surfaceContainerHigh,
    alignItems: 'center',
    justifyContent: 'center',
  },
  avatarInitial: {
    ...typography.headlineH1,
    color: colors.primary,
  },
  avatarEditBadge: {
    position: 'absolute',
    bottom: 0,
    right: 0,
    width: 24,
    height: 24,
    borderRadius: 12,
    backgroundColor: colors.primary,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 2,
    borderColor: '#ffffff',
  },
  profileName: {
    ...typography.headlineH2,
    color: colors.onBackground,
    marginBottom: 4,
  },
  profileEmail: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
    marginBottom: spacing.sm,
  },
  planBadge: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.full,
    paddingHorizontal: spacing.md,
    paddingVertical: 4,
    borderWidth: 1,
    borderColor: colors.primary,
  },
  planBadgeText: {
    ...typography.caption,
    color: colors.primary,
    letterSpacing: 0.5,
  },
  section: {
    backgroundColor: '#ffffff',
    borderRadius: 28,
    overflow: 'hidden',
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    shadowColor: '#0b1c30',
    shadowOffset: { width: 0, height: 8 },
    shadowOpacity: 0.04,
    shadowRadius: 14,
    elevation: 1,
  },
  sectionHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
    borderBottomWidth: 1,
    borderBottomColor: colors.outlineVariant,
  },
  sectionTitleRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.sm,
  },
  sectionTitle: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  addBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 4,
  },
  addBtnText: {
    ...typography.labelSm,
    color: colors.primary,
  },
  emptyChildren: {
    alignItems: 'center',
    paddingVertical: spacing.xxl,
    gap: spacing.sm,
  },
  emptyChildrenText: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
  },
  childRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
    gap: spacing.md,
  },
  childAvatar: {
    width: 40,
    height: 40,
    borderRadius: 20,
    backgroundColor: colors.surfaceContainerLow,
    alignItems: 'center',
    justifyContent: 'center',
  },
  childInfo: {
    flex: 1,
  },
  childName: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  childDetail: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  settingsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
    gap: spacing.md,
  },
  settingsRowIcon: {
    width: 32,
    height: 32,
    borderRadius: 8,
    backgroundColor: colors.surfaceContainerLow,
    alignItems: 'center',
    justifyContent: 'center',
  },
  settingsRowText: {
    flex: 1,
  },
  settingsRowLabel: {
    ...typography.bodyBase,
    color: colors.onBackground,
  },
  settingsRowSub: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: colors.outlineVariant,
  },
  prefRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
  },
  prefIcon: {
    marginRight: spacing.md,
  },
  prefLabel: {
    ...typography.bodyBase,
    color: colors.onBackground,
    flex: 1,
  },
  alternarBadge: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.full,
    paddingHorizontal: spacing.md,
    paddingVertical: 4,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  alternarText: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  signOutBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    gap: spacing.sm,
    marginTop: spacing.sm,
    paddingVertical: spacing.lg,
    borderRadius: 24,
    borderWidth: 1,
    borderColor: colors.errorContainer,
    backgroundColor: '#fff5f5',
  },
  signOutText: {
    ...typography.bodyBold,
    color: colors.error,
  },
  versionText: {
    ...typography.caption,
    color: colors.outline,
    textAlign: 'center',
    marginTop: spacing.lg,
  },
});
