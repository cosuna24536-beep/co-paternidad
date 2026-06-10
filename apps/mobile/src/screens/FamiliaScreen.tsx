import { useEffect, useMemo, useState } from 'react';
import {
  ActivityIndicator,
  Linking,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  TouchableOpacity,
  View,
} from 'react-native';
import { MaterialIcons } from '@expo/vector-icons';
import { getApiSetupState } from '../config/api';
import { getPublicLegalSetupState, getPublicLegalUrl, type PublicLegalLinkKey } from '../config/publicLinks';
import { getRevenueCatSetupState } from '../config/revenueCat';
import { useActiveFamily } from '../hooks/useActiveFamily';
import { useFamilySubscription } from '../hooks/useFamilySubscription';
import {
  registerWithEmail,
  reauthenticateEmailUser,
  sendPasswordReset,
  signInWithEmail,
  signOutCurrentUser,
  subscribeToAuthState,
  type AppUser,
} from '../services/auth/emailAuth';
import {
  configureRevenueCatForFamily,
  getRevenueCatPackageOptions,
  purchaseRevenueCatPackageForFamily,
  restoreRevenueCatPurchases,
  type RevenueCatPackageOption,
} from '../services/billing/revenueCat';
import { grantEmulatorEssentialAccess } from '../services/billing/familySubscriptionRepository';
import {
  createChildProfile,
  createFamily,
  createInviteCode,
  deactivateFamilyMember,
  joinFamilyWithInviteCode,
  subscribeChildProfiles,
  subscribeFamilyMembers,
  updateFamilyMemberRole,
} from '../services/family/familyRepository';
import {
  requestAccountDeletion,
  requestDataExport,
  getMyPrivacyRequests,
  type PrivacyRequestResult,
  type PrivacyRequestType,
} from '../services/privacy/privacyRepository';
import {
  FAMILY_ROLES,
  type ChildProfile,
  type FamilyMember,
  type FamilyRole,
} from '../domain/family';
import {
  SUBSCRIPTION_PLANS,
  SUBSCRIPTION_STATUS,
  getSubscriptionPlan,
} from '../domain/subscriptions';
import { colors, spacing, radius, typography } from '../theme';

const APPLE_SUBSCRIPTIONS_URL = 'https://apps.apple.com/account/subscriptions';
const GOOGLE_PLAY_SUBSCRIPTIONS_URL = 'https://play.google.com/store/account/subscriptions';
const isPlusIaLaunchEnabled = process.env.EXPO_PUBLIC_ENABLE_PLUS_IA === 'true';

function roleLabel(role: FamilyRole) {
  const labels: Record<FamilyRole, string> = {
    payer: 'Pagador',
    coParent: 'Co-padre/madre',
    guardian: 'Tutor',
    viewer: 'Vista limitada',
  };
  return labels[role] ?? role;
}

function isManagerRole(role: FamilyRole) {
  return ([FAMILY_ROLES.PAYER, FAMILY_ROLES.CO_PARENT, FAMILY_ROLES.GUARDIAN] as FamilyRole[]).includes(role);
}

function getErrorMessage(error: unknown) {
  if (error instanceof Error) return error.message;
  return 'Error inesperado.';
}

export function FamiliaScreen() {
  const apiState = useMemo(() => getApiSetupState(), []);
  const publicLegalState = useMemo(() => getPublicLegalSetupState(), []);
  const revenueCatState = useMemo(() => getRevenueCatSetupState(), []);

  const [user, setUser] = useState<AppUser | null>(null);
  const [authMode, setAuthMode] = useState<'register' | 'signIn'>('register');
  const [displayName, setDisplayName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [familyName, setFamilyName] = useState('');
  const [childName, setChildName] = useState('');
  const [inviteCode, setInviteCode] = useState('');
  const [generatedCode, setGeneratedCode] = useState<string | null>(null);
  const [familyMembers, setFamilyMembers] = useState<FamilyMember[]>([]);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [packageOptions, setPackageOptions] = useState<RevenueCatPackageOption[]>([]);
  const [privacyRequests, setPrivacyRequests] = useState<PrivacyRequestResult[]>([]);
  const [accountDeletionPassword, setAccountDeletionPassword] = useState('');
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [isLoading, setIsLoading] = useState(false);
  const [billingReady, setBillingReady] = useState(false);

  const { activeFamilyId, setActiveFamilyId } = useActiveFamily({
    apiConfigured: apiState.configured,
    userId: user?.uid ?? null,
  });

  const { subscription, isLoadingSubscription, hasEssentialAccess, hasAiAccess } =
    useFamilySubscription({
      familyId: activeFamilyId,
      apiConfigured: apiState.configured,
    });

  const currentMember = familyMembers.find((m) => m.userId === user?.uid);
  const canManageFamily = currentMember ? isManagerRole(currentMember.role) : false;
  const isCurrentUserPayer =
    subscription.payerUserId
      ? subscription.payerUserId === user?.uid
      : currentMember?.role === FAMILY_ROLES.PAYER;
  const canManageMembers = Boolean(
    currentMember &&
      user &&
      (currentMember.role === FAMILY_ROLES.PAYER || subscription.payerUserId === user.uid)
  );
  const activePlan = useMemo(() => getSubscriptionPlan(subscription.planId), [subscription.planId]);
  const activeChildren = childProfiles.filter((c) => c.isActive);
  const activeMembers = familyMembers.filter((m) => m.isActive);

  useEffect(() => {
    if (!apiState.configured) return;
    return subscribeToAuthState(setUser);
  }, [apiState.configured]);

  useEffect(() => {
    if (!activeFamilyId || !apiState.configured) {
      setFamilyMembers([]);
      setChildProfiles([]);
      return;
    }
    const unsub1 = subscribeFamilyMembers(activeFamilyId, setFamilyMembers, () => {});
    const unsub2 = subscribeChildProfiles(activeFamilyId, setChildProfiles, () => {});
    return () => { unsub1(); unsub2(); };
  }, [activeFamilyId, apiState.configured]);

  useEffect(() => {
    if (!revenueCatState.configuredForCurrentPlatform || !activeFamilyId) return;
    configureRevenueCatForFamily(activeFamilyId)
      .then((r) => setBillingReady(r.configured))
      .catch(() => setBillingReady(false));
  }, [activeFamilyId, revenueCatState.configuredForCurrentPlatform]);

  useEffect(() => {
    if (!billingReady || !activeFamilyId) { setPackageOptions([]); return; }
    getRevenueCatPackageOptions()
      .then((r) => setPackageOptions(r.packages))
      .catch(() => setPackageOptions([]));
  }, [billingReady, activeFamilyId]);

  useEffect(() => {
    if (!apiState.configured || !user) { setPrivacyRequests([]); return; }
    getMyPrivacyRequests()
      .then((r) => setPrivacyRequests(r.requests))
      .catch(() => {});
  }, [apiState.configured, user]);

  async function handleAuth() {
    if (!apiState.configured) { setStatusMessage('Servicio no disponible.'); return; }
    try {
      setIsLoading(true);
      setStatusMessage('Procesando...');
      const nextUser =
        authMode === 'register'
          ? await registerWithEmail({ displayName, email, password })
          : await signInWithEmail({ email, password });
      setUser(nextUser);
      setStatusMessage('Sesión activa.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
    finally { setIsLoading(false); }
  }

  async function handleSignOut() {
    try {
      await signOutCurrentUser();
      setUser(null);
      setStatusMessage('Sesión cerrada.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
  }

  async function handlePasswordReset() {
    if (!email.trim()) { setStatusMessage('Escribe tu email.'); return; }
    try {
      await sendPasswordReset({ email });
      setStatusMessage('Revisa tu correo para recuperar el acceso.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
  }

  async function handleCreateFamily() {
    if (!user || !familyName.trim()) { setStatusMessage('Escribe el nombre de la familia.'); return; }
    try {
      setIsLoading(true);
      setStatusMessage('Creando familia...');
      const result = await createFamily({
        displayName: displayName || user.displayName || 'Adulto',
        familyName,
        childName: childName || 'Mi hijo/a',
      });
      await setActiveFamilyId(result.familyId);
      const code = await createInviteCode(result.familyId);
      setGeneratedCode(code);
      setStatusMessage('Familia creada.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
    finally { setIsLoading(false); }
  }

  async function handleJoinFamily() {
    if (!user || !inviteCode.trim()) { setStatusMessage('Escribe el código de invitación.'); return; }
    try {
      setIsLoading(true);
      setStatusMessage('Uniéndose...');
      const familyId = await joinFamilyWithInviteCode({
        displayName: displayName || user.displayName || 'Adulto',
        inviteCode: inviteCode.trim().toUpperCase(),
      });
      await setActiveFamilyId(familyId);
      setStatusMessage('Te uniste a la familia.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
    finally { setIsLoading(false); }
  }

  async function handleAddChild(name: string) {
    if (!user || !activeFamilyId || !canManageFamily || !name.trim()) return;
    try {
      await createChildProfile({ familyId: activeFamilyId, displayName: name });
      setStatusMessage('Perfil de hijo creado.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
  }

  async function handlePurchase(option: RevenueCatPackageOption) {
    if (!user || !activeFamilyId) return;
    try {
      setIsLoading(true);
      await purchaseRevenueCatPackageForFamily(option, {
        familyId: activeFamilyId,
        userEmail: user.email,
        userId: user.uid,
      });
      setStatusMessage('Compra recibida. Esperando confirmación.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
    finally { setIsLoading(false); }
  }

  async function handleRestorePurchases() {
    if (!user || !activeFamilyId) return;
    try {
      setIsLoading(true);
      const r = await restoreRevenueCatPurchases({
        familyId: activeFamilyId,
        userEmail: user.email,
        userId: user.uid,
      });
      setStatusMessage(r.entitlements.length > 0 ? 'Compras restauradas.' : 'Sin compras para restaurar.');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
    finally { setIsLoading(false); }
  }

  async function handleGrantEmulatorAccess() {
    if (!user || !activeFamilyId) return;
    try {
      setIsLoading(true);
      const r = await grantEmulatorEssentialAccess(activeFamilyId);
      setStatusMessage(`Esencial local activo hasta ${new Date(r.currentPeriodEndsAt).toLocaleDateString('es-MX')}.`);
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
    finally { setIsLoading(false); }
  }

  async function handlePrivacyRequest(type: PrivacyRequestType) {
    if (!user || !apiState.configured) { setStatusMessage('Inicia sesión primero.'); return; }
    try {
      setIsLoading(true);
      if (type === 'account_deletion') {
        if (!accountDeletionPassword) { setStatusMessage('Confirma tu password para eliminar cuenta.'); return; }
        await reauthenticateEmailUser(user, accountDeletionPassword);
      }
      const result =
        type === 'account_deletion'
          ? await requestAccountDeletion({ activeFamilyId })
          : await requestDataExport({ activeFamilyId });
      const current = await getMyPrivacyRequests();
      setPrivacyRequests(current.requests);
      setStatusMessage(`Solicitud registrada. Folio: ${result.requestId}`);
      if (type === 'account_deletion') setAccountDeletionPassword('');
    } catch (e) { setStatusMessage(getErrorMessage(e)); }
    finally { setIsLoading(false); }
  }

  async function openLegal(key: PublicLegalLinkKey) {
    const url = getPublicLegalUrl(key);
    if (!url) { setStatusMessage('Páginas legales no configuradas.'); return; }
    await Linking.openURL(url).catch(() => setStatusMessage('No se pudo abrir el enlace.'));
  }

  async function openSubscriptionManagement() {
    const url = Platform.OS === 'android' ? GOOGLE_PLAY_SUBSCRIPTIONS_URL : APPLE_SUBSCRIPTIONS_URL;
    await Linking.openURL(url).catch(() => {});
  }

  return (
    <ScrollView style={styles.screen} contentContainerStyle={styles.content}>
      {/* Status message */}
      {statusMessage && (
        <View style={styles.messageCard}>
          <Text style={styles.messageText}>{statusMessage}</Text>
          <TouchableOpacity onPress={() => setStatusMessage(null)}>
            <MaterialIcons name="close" size={18} color="#92400e" />
          </TouchableOpacity>
        </View>
      )}

      {/* Auth section */}
      {!user ? (
        <View style={styles.section}>
          <Text style={styles.sectionTitle}>Acceso</Text>
          <View style={styles.segmentRow}>
            <TouchableOpacity
              style={[styles.segBtn, authMode === 'register' && styles.segBtnActive]}
              onPress={() => setAuthMode('register')}
            >
              <Text style={[styles.segBtnText, authMode === 'register' && styles.segBtnTextActive]}>
                Registro
              </Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[styles.segBtn, authMode === 'signIn' && styles.segBtnActive]}
              onPress={() => setAuthMode('signIn')}
            >
              <Text style={[styles.segBtnText, authMode === 'signIn' && styles.segBtnTextActive]}>
                Iniciar sesión
              </Text>
            </TouchableOpacity>
          </View>

          {authMode === 'register' && (
            <TextInput
              style={styles.input}
              value={displayName}
              onChangeText={setDisplayName}
              placeholder="Nombre (Mamá, Papá, Tutor)"
              placeholderTextColor={colors.outline}
              autoCorrect={false}
            />
          )}
          <TextInput
            style={styles.input}
            value={email}
            onChangeText={setEmail}
            placeholder="correo@ejemplo.com"
            placeholderTextColor={colors.outline}
            keyboardType="email-address"
            autoCapitalize="none"
            autoCorrect={false}
          />
          <TextInput
            style={styles.input}
            value={password}
            onChangeText={setPassword}
            placeholder="Contraseña (mín. 8 caracteres)"
            placeholderTextColor={colors.outline}
            secureTextEntry
            autoCorrect={false}
          />
          <TouchableOpacity
            style={[styles.primaryBtn, (!apiState.configured || isLoading) && styles.btnDisabled]}
            onPress={handleAuth}
            disabled={!apiState.configured || isLoading}
          >
            {isLoading
              ? <ActivityIndicator color={colors.onPrimary} />
              : <Text style={styles.primaryBtnText}>{authMode === 'register' ? 'Crear cuenta' : 'Entrar'}</Text>
            }
          </TouchableOpacity>
          {authMode === 'signIn' && (
            <TouchableOpacity style={styles.secondaryBtn} onPress={handlePasswordReset}>
              <Text style={styles.secondaryBtnText}>Recuperar contraseña</Text>
            </TouchableOpacity>
          )}
        </View>
      ) : (
        <>
          {/* User info */}
          <View style={styles.userCard}>
            <View style={styles.userAvatarLarge}>
              <Text style={styles.userAvatarText}>
                {(user.displayName ?? user.email ?? 'U')[0].toUpperCase()}
              </Text>
            </View>
            <View style={styles.userInfo}>
              <Text style={styles.userName}>{user.displayName ?? 'Usuario'}</Text>
              <Text style={styles.userEmail}>{user.email}</Text>
              {currentMember && (
                <Text style={styles.userRole}>{roleLabel(currentMember.role)}</Text>
              )}
            </View>
            <TouchableOpacity onPress={handleSignOut} style={styles.signOutBtn}>
              <MaterialIcons name="logout" size={20} color={colors.error} />
            </TouchableOpacity>
          </View>

          {/* Create/join family */}
          {!activeFamilyId && (
            <View style={styles.section}>
              <Text style={styles.sectionTitle}>Crear o unirse a familia</Text>
              <TextInput
                style={styles.input}
                value={familyName}
                onChangeText={setFamilyName}
                placeholder="Nombre de la familia"
                placeholderTextColor={colors.outline}
                autoCorrect={false}
              />
              <TextInput
                style={styles.input}
                value={childName}
                onChangeText={setChildName}
                placeholder="Nombre del primer hijo/a"
                placeholderTextColor={colors.outline}
                autoCorrect={false}
              />
              <TouchableOpacity
                style={[styles.primaryBtn, isLoading && styles.btnDisabled]}
                onPress={handleCreateFamily}
                disabled={isLoading}
              >
                <Text style={styles.primaryBtnText}>Crear familia</Text>
              </TouchableOpacity>
              <View style={styles.dividerRow}>
                <View style={styles.divider} />
                <Text style={styles.dividerText}>o</Text>
                <View style={styles.divider} />
              </View>
              <TextInput
                style={styles.input}
                value={inviteCode}
                onChangeText={setInviteCode}
                placeholder="Código de invitación (ABC123)"
                placeholderTextColor={colors.outline}
                autoCapitalize="characters"
                autoCorrect={false}
              />
              <TouchableOpacity
                style={[styles.secondaryBtn, isLoading && styles.btnDisabled]}
                onPress={handleJoinFamily}
                disabled={isLoading || !inviteCode.trim()}
              >
                <Text style={styles.secondaryBtnText}>Unirse con código</Text>
              </TouchableOpacity>
              {generatedCode && (
                <View style={styles.codeCard}>
                  <Text style={styles.codeLabel}>Código de invitación</Text>
                  <Text style={styles.codeValue}>{generatedCode}</Text>
                </View>
              )}
            </View>
          )}

          {/* Children profiles */}
          {activeFamilyId && (
            <View style={styles.section}>
              <Text style={styles.sectionTitle}>Perfiles de hijos</Text>
              {activeChildren.length === 0 ? (
                <Text style={styles.emptyLine}>Sin perfiles de hijos activos.</Text>
              ) : (
                activeChildren.map((child) => (
                  <View key={child.id} style={styles.memberRow}>
                    <View style={styles.memberAvatar}>
                      <Text style={styles.memberAvatarText}>{child.avatarLabel}</Text>
                    </View>
                    <View style={styles.memberInfoWrap}>
                      <Text style={styles.memberName}>{child.displayName}</Text>
                      {child.birthDate && (
                        <Text style={styles.memberMeta}>{child.birthDate}</Text>
                      )}
                    </View>
                  </View>
                ))
              )}
            </View>
          )}

          {/* Family members */}
          {activeFamilyId && (
            <View style={styles.section}>
              <View style={styles.sectionHeaderRow}>
                <Text style={styles.sectionTitle}>Adultos autorizados</Text>
                {generatedCode ? null : activeFamilyId && canManageFamily ? (
                  <TouchableOpacity
                    onPress={async () => {
                      try {
                        const code = await createInviteCode(activeFamilyId);
                        setGeneratedCode(code);
                        setStatusMessage('Código generado.');
                      } catch (e) { setStatusMessage(getErrorMessage(e)); }
                    }}
                    style={styles.inviteBtn}
                  >
                    <MaterialIcons name="person-add" size={18} color={colors.primary} />
                    <Text style={styles.inviteBtnText}>Invitar</Text>
                  </TouchableOpacity>
                ) : null}
              </View>
              {generatedCode && (
                <View style={styles.codeCard}>
                  <Text style={styles.codeLabel}>Código de invitación</Text>
                  <Text style={styles.codeValue}>{generatedCode}</Text>
                </View>
              )}
              {activeMembers.map((member) => (
                <View key={member.id} style={styles.memberRow}>
                  <View style={styles.memberAvatar}>
                    <Text style={styles.memberAvatarText}>
                      {member.displayName[0].toUpperCase()}
                    </Text>
                  </View>
                  <View style={styles.memberInfoWrap}>
                    <Text style={styles.memberName}>
                      {member.displayName}
                      {member.userId === user?.uid ? ' (tú)' : ''}
                    </Text>
                    <Text style={styles.memberMeta}>{roleLabel(member.role)}</Text>
                  </View>
                  <View style={[styles.memberStatusDot, { backgroundColor: member.isActive ? '#16a34a' : colors.outline }]} />
                </View>
              ))}
            </View>
          )}

          {/* Subscription */}
          {activeFamilyId && (
            <View style={styles.section}>
              <Text style={styles.sectionTitle}>Suscripción familiar</Text>
              <View style={styles.subStatusRow}>
                <View style={styles.subStatusLeft}>
                  <Text style={styles.subStatusLabel}>
                    {isLoadingSubscription ? 'Cargando...' : (activePlan?.displayName ?? 'Sin plan')}
                  </Text>
                  <Text style={styles.subStatusSub}>
                    {subscription.status === SUBSCRIPTION_STATUS.ACTIVE
                      ? 'Activa'
                      : subscription.status === SUBSCRIPTION_STATUS.TRIALING
                        ? 'Prueba gratuita'
                        : 'Sin suscripción activa'}
                  </Text>
                </View>
                <View style={[styles.accessPill, hasEssentialAccess ? styles.pillOn : styles.pillOff]}>
                  <Text style={[styles.pillText, hasEssentialAccess ? styles.pillTextOn : styles.pillTextOff]}>
                    {hasEssentialAccess ? 'Activa' : 'Inactiva'}
                  </Text>
                </View>
              </View>
              {!hasEssentialAccess && packageOptions.length > 0 && packageOptions
                .filter((o) => o.planId === 'essential_monthly' || (isPlusIaLaunchEnabled && o.planId === 'plus_ia_monthly'))
                .map((option) => (
                  <TouchableOpacity
                    key={`${option.offeringId}:${option.id}`}
                    style={styles.primaryBtn}
                    onPress={() => handlePurchase(option)}
                    disabled={isLoading}
                  >
                    <Text style={styles.primaryBtnText}>
                      {option.title || option.productId} — {option.priceLabel}
                    </Text>
                  </TouchableOpacity>
                ))
              }
              {!hasEssentialAccess && packageOptions.length === 0 && (
                <TouchableOpacity style={styles.primaryBtn} onPress={() => setStatusMessage('No hay planes disponibles en este momento.')}>
                  <Text style={styles.primaryBtnText}>Iniciar suscripción</Text>
                </TouchableOpacity>
              )}
              <TouchableOpacity style={styles.secondaryBtn} onPress={handleRestorePurchases} disabled={isLoading}>
                <Text style={styles.secondaryBtnText}>Restaurar compras</Text>
              </TouchableOpacity>
              <TouchableOpacity style={styles.secondaryBtn} onPress={openSubscriptionManagement}>
                <Text style={styles.secondaryBtnText}>Gestionar suscripción</Text>
              </TouchableOpacity>
              {!hasEssentialAccess && (
                <TouchableOpacity style={styles.secondaryBtn} onPress={handleGrantEmulatorAccess} disabled={isLoading}>
                  <Text style={styles.secondaryBtnText}>Activar Esencial local (dev)</Text>
                </TouchableOpacity>
              )}
            </View>
          )}

          {/* Privacy & settings */}
          <View style={styles.section}>
            <Text style={styles.sectionTitle}>Privacidad y soporte</Text>
            <TouchableOpacity style={styles.settingsRow} onPress={() => openLegal('privacy')}>
              <MaterialIcons name="privacy-tip" size={20} color={colors.onSurfaceVariant} />
              <Text style={styles.settingsRowText}>Política de privacidad</Text>
              <MaterialIcons name="chevron-right" size={20} color={colors.outline} />
            </TouchableOpacity>
            <TouchableOpacity style={styles.settingsRow} onPress={() => openLegal('terms')}>
              <MaterialIcons name="gavel" size={20} color={colors.onSurfaceVariant} />
              <Text style={styles.settingsRowText}>Términos y condiciones</Text>
              <MaterialIcons name="chevron-right" size={20} color={colors.outline} />
            </TouchableOpacity>
            <TouchableOpacity style={styles.settingsRow} onPress={() => openLegal('support')}>
              <MaterialIcons name="support-agent" size={20} color={colors.onSurfaceVariant} />
              <Text style={styles.settingsRowText}>Soporte</Text>
              <MaterialIcons name="chevron-right" size={20} color={colors.outline} />
            </TouchableOpacity>
            <View style={styles.dividerLine} />
            <TouchableOpacity
              style={styles.settingsRow}
              onPress={() => handlePrivacyRequest('data_export')}
              disabled={!user || isLoading}
            >
              <MaterialIcons name="download" size={20} color={colors.onSurfaceVariant} />
              <Text style={styles.settingsRowText}>Exportar mis datos</Text>
              <MaterialIcons name="chevron-right" size={20} color={colors.outline} />
            </TouchableOpacity>
            <View style={styles.dividerLine} />
            <Text style={styles.dangerLabel}>Zona de riesgo</Text>
            <TextInput
              style={styles.input}
              value={accountDeletionPassword}
              onChangeText={setAccountDeletionPassword}
              placeholder="Contraseña para eliminar cuenta"
              placeholderTextColor={colors.outline}
              secureTextEntry
              autoCorrect={false}
            />
            <TouchableOpacity
              style={[styles.dangerBtn, (!user || !accountDeletionPassword.trim() || isLoading) && styles.btnDisabled]}
              onPress={() => handlePrivacyRequest('account_deletion')}
              disabled={!user || !accountDeletionPassword.trim() || isLoading}
            >
              <MaterialIcons name="delete-forever" size={18} color={colors.onPrimary} />
              <Text style={styles.primaryBtnText}>Eliminar cuenta</Text>
            </TouchableOpacity>
          </View>
        </>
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
  messageCard: {
    backgroundColor: '#fefce8',
    borderRadius: radius.md,
    padding: spacing.md,
    borderWidth: 1,
    borderColor: '#fde68a',
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    gap: spacing.sm,
  },
  messageText: {
    ...typography.labelSm,
    color: '#92400e',
    flex: 1,
  },
  section: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: radius.md,
    padding: spacing.lg,
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  sectionTitle: {
    ...typography.headlineH2,
    color: colors.onBackground,
  },
  sectionHeaderRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  segmentRow: {
    flexDirection: 'row',
    borderRadius: radius.md,
    overflow: 'hidden',
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  segBtn: {
    flex: 1,
    paddingVertical: spacing.md,
    alignItems: 'center',
    backgroundColor: colors.surfaceContainerLow,
  },
  segBtnActive: {
    backgroundColor: colors.primary,
  },
  segBtnText: {
    ...typography.labelMd,
    color: colors.onSurfaceVariant,
  },
  segBtnTextActive: {
    color: colors.onPrimary,
  },
  input: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
    paddingHorizontal: spacing.lg,
    paddingVertical: spacing.md,
    ...typography.bodyBase,
    color: colors.onBackground,
  },
  primaryBtn: {
    backgroundColor: colors.primary,
    borderRadius: radius.md,
    paddingVertical: spacing.md,
    paddingHorizontal: spacing.lg,
    alignItems: 'center',
    flexDirection: 'row',
    justifyContent: 'center',
    gap: spacing.sm,
  },
  primaryBtnText: {
    ...typography.bodyBold,
    color: colors.onPrimary,
  },
  secondaryBtn: {
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.md,
    paddingVertical: spacing.md,
    paddingHorizontal: spacing.lg,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  secondaryBtnText: {
    ...typography.labelMd,
    color: colors.primary,
  },
  dangerBtn: {
    backgroundColor: colors.error,
    borderRadius: radius.md,
    paddingVertical: spacing.md,
    paddingHorizontal: spacing.lg,
    alignItems: 'center',
    flexDirection: 'row',
    justifyContent: 'center',
    gap: spacing.sm,
  },
  btnDisabled: {
    opacity: 0.45,
  },
  dividerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
  },
  divider: {
    flex: 1,
    height: 1,
    backgroundColor: colors.outlineVariant,
  },
  dividerText: {
    ...typography.caption,
    color: colors.outline,
  },
  dividerLine: {
    height: 1,
    backgroundColor: colors.outlineVariant,
  },
  codeCard: {
    backgroundColor: colors.surfaceContainer,
    borderRadius: radius.md,
    padding: spacing.lg,
    alignItems: 'center',
    gap: spacing.xs,
  },
  codeLabel: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  codeValue: {
    fontFamily: 'Inter_700Bold',
    fontSize: 24,
    letterSpacing: 4,
    color: colors.primary,
  },
  userCard: {
    backgroundColor: colors.surfaceContainerLowest,
    borderRadius: radius.md,
    padding: spacing.lg,
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  userAvatarLarge: {
    width: 56,
    height: 56,
    borderRadius: 28,
    backgroundColor: colors.surfaceContainer,
    alignItems: 'center',
    justifyContent: 'center',
  },
  userAvatarText: {
    fontFamily: 'Inter_700Bold',
    fontSize: 22,
    color: colors.primary,
  },
  userInfo: {
    flex: 1,
    gap: 2,
  },
  userName: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  userEmail: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  userRole: {
    ...typography.caption,
    color: colors.primary,
    fontFamily: 'Inter_600SemiBold',
  },
  signOutBtn: {
    padding: spacing.sm,
  },
  emptyLine: {
    ...typography.bodyBase,
    color: colors.onSurfaceVariant,
  },
  memberRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
    paddingVertical: spacing.xs,
  },
  memberAvatar: {
    width: 40,
    height: 40,
    borderRadius: 20,
    backgroundColor: colors.surfaceContainer,
    alignItems: 'center',
    justifyContent: 'center',
  },
  memberAvatarText: {
    ...typography.bodyBold,
    color: colors.primary,
  },
  memberInfoWrap: {
    flex: 1,
    gap: 2,
  },
  memberName: {
    ...typography.labelMd,
    color: colors.onBackground,
  },
  memberMeta: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  memberStatusDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  inviteBtn: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.xs,
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.sm,
    backgroundColor: colors.surfaceContainerLow,
    borderRadius: radius.full,
    borderWidth: 1,
    borderColor: colors.outlineVariant,
  },
  inviteBtnText: {
    ...typography.caption,
    color: colors.primary,
    fontFamily: 'Inter_600SemiBold',
  },
  subStatusRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  subStatusLeft: {
    gap: 2,
  },
  subStatusLabel: {
    ...typography.bodyBold,
    color: colors.onBackground,
  },
  subStatusSub: {
    ...typography.caption,
    color: colors.onSurfaceVariant,
  },
  accessPill: {
    paddingHorizontal: spacing.md,
    paddingVertical: spacing.xs,
    borderRadius: radius.full,
    borderWidth: 1,
  },
  pillOn: {
    backgroundColor: '#dcfce7',
    borderColor: '#86efac',
  },
  pillOff: {
    backgroundColor: colors.surfaceContainerLow,
    borderColor: colors.outlineVariant,
  },
  pillText: {
    ...typography.caption,
    fontFamily: 'Inter_600SemiBold',
  },
  pillTextOn: { color: '#16a34a' },
  pillTextOff: { color: colors.outline },
  settingsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: spacing.md,
    paddingVertical: spacing.sm,
  },
  settingsRowText: {
    ...typography.bodyBase,
    color: colors.onBackground,
    flex: 1,
  },
  dangerLabel: {
    ...typography.labelSm,
    color: colors.error,
    fontFamily: 'Inter_600SemiBold',
    textTransform: 'uppercase',
    letterSpacing: 0.5,
  },
});
