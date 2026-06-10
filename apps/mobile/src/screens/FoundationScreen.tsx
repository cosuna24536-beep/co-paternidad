import { useEffect, useMemo, useState, type ComponentProps, type ReactNode } from 'react';
import * as DocumentPicker from 'expo-document-picker';
import {
  Linking,
  Platform,
  Pressable,
  SafeAreaView,
  ScrollView,
  StyleSheet,
  Text,
  TextInput,
  View,
  useWindowDimensions
} from 'react-native';
import { getApiSetupState } from '../config/api';
import {
  getPublicLegalSetupState,
  getPublicLegalUrl,
  type PublicLegalLinkKey
} from '../config/publicLinks';
import { getRevenueCatSetupState } from '../config/revenueCat';
import {
  FAMILY_ROLES,
  type ChildProfile,
  type FamilyMember,
  type FamilyRole
} from '../domain/family';
import {
  FAMILY_FILE_FOLDERS,
  familyFileFolderLabel,
  type FamilyFileFolder,
  type FamilyFileRecord
} from '../domain/familyFiles';
import {
  AGREEMENT_STATUS,
  EVENT_STATUS,
  EXPENSE_STATUS,
  type FamilyEvent,
  type FamilyExpense,
  type AgreementRequest
} from '../domain/core';
import {
  ENTITLEMENTS,
  SUBSCRIPTION_PLANS,
  SUBSCRIPTION_STATUS,
  getSubscriptionPlan
} from '../domain/subscriptions';
import { useActiveFamily } from '../hooks/useActiveFamily';
import { useFamilySubscription } from '../hooks/useFamilySubscription';
import {
  registerWithEmail,
  reauthenticateEmailUser,
  sendPasswordReset,
  signInWithEmail,
  signOutCurrentUser,
  subscribeToAuthState,
  type AppUser
} from '../services/auth/emailAuth';
import {
  configureRevenueCatForFamily,
  getRevenueCatPackageOptions,
  purchaseRevenueCatPackageForFamily,
  restoreRevenueCatPurchases,
  type RevenueCatPackageOption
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
  updateFamilyMemberRole
} from '../services/family/familyRepository';
import {
  subscribeFamilyFiles,
  uploadFamilyFile
} from '../services/files/familyFileRepository';
import {
  createAgreementRequest,
  createFamilyEvent,
  createFamilyExpense,
  respondToAgreementRequest,
  subscribeAgreementRequests,
  subscribeFamilyEvents,
  subscribeFamilyExpenses,
  type AgreementResponseStatus
} from '../services/core/coreRepository';
import {
  getMyPrivacyRequests,
  requestAccountDeletion,
  requestDataExport,
  type PrivacyRequestResult,
  type PrivacyRequestStatus,
  type PrivacyRequestType
} from '../services/privacy/privacyRepository';

const statusCopy = {
  ready: 'Listo',
  pending: 'Pendiente'
};
const isPlusIaLaunchEnabled = process.env.EXPO_PUBLIC_ENABLE_PLUS_IA === 'true';
const showTechnicalStatus =
  process.env.EXPO_PUBLIC_SHOW_TECHNICAL_STATUS === 'true';
const manageableMemberRoles: Exclude<FamilyRole, 'payer'>[] = [
  FAMILY_ROLES.CO_PARENT,
  FAMILY_ROLES.GUARDIAN,
  FAMILY_ROLES.VIEWER
];
const agreementTypes: AgreementRequest['type'][] = [
  'schedule_change',
  'expense_review',
  'document_request'
];
const todayIsoDate = new Date().toISOString().slice(0, 10);
const APPLE_SUBSCRIPTIONS_URL = 'https://apps.apple.com/account/subscriptions';
const GOOGLE_PLAY_SUBSCRIPTIONS_URL =
  'https://play.google.com/store/account/subscriptions';

export function FoundationScreen() {
  const { width: viewportWidth } = useWindowDimensions();
  const contentWidth = Math.max(240, Math.min(viewportWidth - 120, 640));
  const apiState = useMemo(() => getApiSetupState(), []);
  const publicLegalState = useMemo(() => getPublicLegalSetupState(), []);
  const revenueCatState = useMemo(() => getRevenueCatSetupState(), []);
  const [billingStatus, setBillingStatus] = useState(statusCopy.pending);
  const [authMode, setAuthMode] = useState<'register' | 'signIn'>('register');
  const [user, setUser] = useState<AppUser | null>(null);
  const [displayName, setDisplayName] = useState('Mama');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [familyName, setFamilyName] = useState('Familia de Sofia');
  const [childName, setChildName] = useState('Sofia');
  const [newChildName, setNewChildName] = useState('Diego');
  const [inviteCode, setInviteCode] = useState('');
  const [activeChildId, setActiveChildId] = useState<string | null>(null);
  const [childProfiles, setChildProfiles] = useState<ChildProfile[]>([]);
  const [familyMembers, setFamilyMembers] = useState<FamilyMember[]>([]);
  const [agreementAssigneeId, setAgreementAssigneeId] = useState<string | null>(null);
  const [generatedInviteCode, setGeneratedInviteCode] = useState<string | null>(null);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [eventCount, setEventCount] = useState(0);
  const [expenseCount, setExpenseCount] = useState(0);
  const [agreementCount, setAgreementCount] = useState(0);
  const [familyEvents, setFamilyEvents] = useState<FamilyEvent[]>([]);
  const [familyExpenses, setFamilyExpenses] = useState<FamilyExpense[]>([]);
  const [eventTitle, setEventTitle] = useState('Cita escolar');
  const [eventDate, setEventDate] = useState(todayIsoDate);
  const [eventTime, setEventTime] = useState('16:00');
  const [eventLocation, setEventLocation] = useState('Escuela');
  const [expenseDescription, setExpenseDescription] = useState('Material escolar');
  const [expenseAmountMXN, setExpenseAmountMXN] = useState('250');
  const [agreementType, setAgreementType] = useState<AgreementRequest['type']>('schedule_change');
  const [agreementTitle, setAgreementTitle] = useState('Confirmar ajuste de horario');
  const [agreementDescription, setAgreementDescription] = useState('Propuesta concreta para revisar y responder.');
  const [agreementRequests, setAgreementRequests] = useState<AgreementRequest[]>([]);
  const [familyFiles, setFamilyFiles] = useState<FamilyFileRecord[]>([]);
  const [privacyRequests, setPrivacyRequests] = useState<PrivacyRequestResult[]>([]);
  const [accountDeletionPassword, setAccountDeletionPassword] = useState('');
  const [coreActionInProgress, setCoreActionInProgress] = useState(false);
  const [fileUploadInProgress, setFileUploadInProgress] = useState(false);
  const [packageOptions, setPackageOptions] = useState<RevenueCatPackageOption[]>([]);
  const [isLoadingPackages, setIsLoadingPackages] = useState(false);
  const [purchaseInProgress, setPurchaseInProgress] = useState(false);
  const [privacyActionInProgress, setPrivacyActionInProgress] = useState(false);
  const [memberActionInProgress, setMemberActionInProgress] = useState(false);
  const {
    activeFamilyId,
    isLoadingActiveFamily,
    setActiveFamilyId
  } = useActiveFamily({
    apiConfigured: apiState.configured,
    userId: user?.uid ?? null
  });
  const {
    subscription,
    isLoadingSubscription,
    subscriptionError,
    hasEssentialAccess,
    hasAiAccess
  } = useFamilySubscription({
    familyId: activeFamilyId,
    apiConfigured: apiState.configured
  });
  const activePlan = useMemo(
    () => getSubscriptionPlan(subscription.planId),
    [subscription.planId]
  );
  const activeChildren = useMemo(
    () => childProfiles.filter((child) => child.isActive),
    [childProfiles]
  );
  const activeChild = useMemo(
    () => activeChildren.find((child) => child.id === activeChildId) ?? null,
    [activeChildId, activeChildren]
  );
  const activeAdultMembers = useMemo(
    () => familyMembers.filter((member) => member.isActive),
    [familyMembers]
  );
  const currentFamilyMember = useMemo(
    () => familyMembers.find((member) => member.userId === user?.uid) ?? null,
    [familyMembers, user?.uid]
  );
  const canManageActiveFamily = useMemo(
    () => currentFamilyMember ? isManagerRole(currentFamilyMember.role) : false,
    [currentFamilyMember]
  );
  const isCurrentUserPayer =
    subscription.payerUserId ? subscription.payerUserId === user?.uid : currentFamilyMember?.role === FAMILY_ROLES.PAYER;
  const canManageFamilyMembers = Boolean(
    currentFamilyMember &&
    user &&
    (
      currentFamilyMember.role === FAMILY_ROLES.PAYER ||
      subscription.payerUserId === user.uid
    )
  );
  const availablePurchaseOptions = useMemo(
    () =>
      filterAvailablePurchaseOptions({
        hasAiAccess,
        hasEssentialAccess,
        isCurrentUserPayer,
        isPlusIaLaunchEnabled,
        options: packageOptions
      }),
    [hasAiAccess, hasEssentialAccess, isCurrentUserPayer, packageOptions]
  );
  const subscriptionActionLabel = useMemo(
    () =>
      getSubscriptionActionLabel({
        hasAiAccess,
        hasEssentialAccess,
        isCurrentUserPayer,
        isPlusIaLaunchEnabled
      }),
    [hasAiAccess, hasEssentialAccess, isCurrentUserPayer]
  );
  const subscriptionGuidance = useMemo(
    () =>
      getSubscriptionGuidance({
        hasAiAccess,
        hasEssentialAccess,
        isCurrentUserPayer,
        isPlusIaLaunchEnabled
      }),
    [hasAiAccess, hasEssentialAccess, isCurrentUserPayer]
  );

  useEffect(() => {
    if (!revenueCatState.configuredForCurrentPlatform) {
      setBillingStatus('No disponible');
      return;
    }

    if (!activeFamilyId) {
      setBillingStatus('Esperando familia');
      return;
    }

    configureRevenueCatForFamily(activeFamilyId)
      .then((result) => {
        setBillingStatus(result.configured ? statusCopy.ready : 'No disponible');
      })
      .catch((error) => {
        setBillingStatus('Error');
        setStatusMessage(getErrorMessage(error));
      });
  }, [activeFamilyId, revenueCatState.configuredForCurrentPlatform]);

  useEffect(() => {
    let isMounted = true;

    async function loadPackages() {
      if (!activeFamilyId || billingStatus !== statusCopy.ready) {
        setPackageOptions([]);
        setIsLoadingPackages(false);
        return;
      }

      setIsLoadingPackages(true);

      try {
        const result = await getRevenueCatPackageOptions();

        if (isMounted) {
          setPackageOptions(result.packages);
          setIsLoadingPackages(false);
        }
      } catch (error) {
        if (isMounted) {
          setPackageOptions([]);
          setIsLoadingPackages(false);
          setStatusMessage(getErrorMessage(error));
        }
      }
    }

    loadPackages();

    return () => {
      isMounted = false;
    };
  }, [activeFamilyId, billingStatus]);

  useEffect(() => {
    if (!apiState.configured) {
      return;
    }

    try {
      return subscribeToAuthState(setUser);
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  }, [apiState.configured]);

  useEffect(() => {
    if (!activeFamilyId || !apiState.configured) {
      setChildProfiles([]);
      setFamilyMembers([]);
      setActiveChildId(null);
      return;
    }

    const unsubscribeChildren = subscribeChildProfiles(
      activeFamilyId,
      (children) => {
        setChildProfiles(children);
        setActiveChildId((currentChildId) => {
          const activeProfiles = children.filter((child) => child.isActive);

          if (activeProfiles.some((child) => child.id === currentChildId)) {
            return currentChildId;
          }

          return activeProfiles[0]?.id ?? null;
        });
      },
      (error) => setStatusMessage(getErrorMessage(error))
    );
    const unsubscribeMembers = subscribeFamilyMembers(
      activeFamilyId,
      setFamilyMembers,
      (error) => setStatusMessage(getErrorMessage(error))
    );

    return () => {
      unsubscribeChildren();
      unsubscribeMembers();
    };
  }, [activeFamilyId, apiState.configured]);

  useEffect(() => {
    if (!activeFamilyId || !apiState.configured) {
      setEventCount(0);
      setExpenseCount(0);
      setAgreementCount(0);
      setFamilyEvents([]);
      setFamilyExpenses([]);
      setAgreementRequests([]);
      setFamilyFiles([]);
      return;
    }

    const unsubscribers = [
      subscribeFamilyEvents(
        activeFamilyId,
        (items) => {
          setFamilyEvents(items);
          setEventCount(items.length);
        },
        (error) => setStatusMessage(getErrorMessage(error))
      ),
      subscribeFamilyExpenses(
        activeFamilyId,
        (items) => {
          setFamilyExpenses(items);
          setExpenseCount(items.length);
        },
        (error) => setStatusMessage(getErrorMessage(error))
      ),
      subscribeAgreementRequests(
        activeFamilyId,
        (items) => {
          setAgreementRequests(items);
          setAgreementCount(items.length);
        },
        (error) => setStatusMessage(getErrorMessage(error))
      ),
      subscribeFamilyFiles(
        activeFamilyId,
        setFamilyFiles,
        (error) => setStatusMessage(getErrorMessage(error))
      )
    ];

    return () => {
      unsubscribers.forEach((unsubscribe) => unsubscribe());
    };
  }, [activeFamilyId, apiState.configured]);

  useEffect(() => {
    let isMounted = true;

    async function loadPrivacyRequests() {
      if (!apiState.configured || !user) {
        setPrivacyRequests([]);
        return;
      }

      try {
        const result = await getMyPrivacyRequests();

        if (isMounted) {
          setPrivacyRequests(result.requests);
        }
      } catch (error) {
        if (isMounted) {
          setStatusMessage(getErrorMessage(error));
        }
      }
    }

    loadPrivacyRequests();

    return () => {
      isMounted = false;
    };
  }, [apiState.configured, user]);

  useEffect(() => {
    setAgreementAssigneeId((currentAssigneeId) => {
      if (activeAdultMembers.some((member) => member.userId === currentAssigneeId)) {
        return currentAssigneeId;
      }

      return activeAdultMembers[0]?.userId ?? null;
    });
  }, [activeAdultMembers]);

  const handleAuth = async () => {
    if (!apiState.configured) {
      setStatusMessage('El servicio de acceso aun no esta disponible.');
      return;
    }

    try {
      setStatusMessage('Procesando acceso...');
      const nextUser =
        authMode === 'register'
          ? await registerWithEmail({ displayName, email, password })
          : await signInWithEmail({ email, password });
      setUser(nextUser);
      setStatusMessage('Sesion activa.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handleSignOut = async () => {
    try {
      await signOutCurrentUser();
      setUser(null);
      setStatusMessage('Sesion cerrada.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handlePasswordReset = async () => {
    if (!apiState.configured) {
      setStatusMessage('La recuperacion de password aun no esta disponible.');
      return;
    }

    if (!email.trim()) {
      setStatusMessage('Escribe tu email para enviar recuperacion de password.');
      return;
    }

    try {
      setStatusMessage('Enviando recuperacion de password...');
      await sendPasswordReset({ email });
      setStatusMessage('Revisa tu correo para recuperar el acceso.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handleCreateFamily = async () => {
    if (!user) {
      setStatusMessage('Primero inicia sesion.');
      return;
    }

    if (!familyName.trim()) {
      setStatusMessage('Escribe un nombre para la familia.');
      return;
    }

    try {
      setStatusMessage('Creando familia...');
      const result = await createFamily({
        displayName: displayName || user.displayName || 'Adulto autorizado',
        familyName,
        childName
      });
      await setActiveFamilyId(result.familyId);
      setActiveChildId(result.childId);

      try {
        const code = await createInviteCode(result.familyId);
        setGeneratedInviteCode(code);
        setStatusMessage('Familia creada con codigo de invitacion.');
      } catch (error) {
        setGeneratedInviteCode(null);
        setStatusMessage(
          `Familia creada, pero no se pudo generar el codigo: ${getErrorMessage(error)}`
        );
      }
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handleJoinFamily = async () => {
    if (!user) {
      setStatusMessage('Primero inicia sesion.');
      return;
    }

    const normalizedInviteCode = inviteCode.trim().toUpperCase();

    if (!normalizedInviteCode) {
      setStatusMessage('Escribe un codigo de invitacion.');
      return;
    }

    try {
      setStatusMessage('Uniendo a familia...');
      const familyId = await joinFamilyWithInviteCode({
        displayName: displayName || user.displayName || 'Adulto autorizado',
        inviteCode: normalizedInviteCode
      });
      await setActiveFamilyId(familyId);
      setActiveChildId(null);
      setStatusMessage('Te uniste a la familia.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handleCreateChildProfile = async () => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y crea o une una familia.');
      return;
    }

    if (!canManageActiveFamily) {
      setStatusMessage('Tu rol actual no puede crear perfiles de hijos.');
      return;
    }

    if (!newChildName.trim()) {
      setStatusMessage('Escribe el nombre del perfil.');
      return;
    }

    try {
      setStatusMessage('Creando perfil del menor...');
      const childId = await createChildProfile({
        familyId: activeFamilyId,
        displayName: newChildName
      });
      setActiveChildId(childId);
      setNewChildName('');
      setStatusMessage('Perfil creado.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handleUpdateMemberRole = async (
    member: FamilyMember,
    role: Exclude<FamilyRole, 'payer'>
  ) => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y selecciona una familia.');
      return;
    }

    if (!canManageFamilyMembers) {
      setStatusMessage('Solo el pagador familiar puede administrar adultos.');
      return;
    }

    try {
      setMemberActionInProgress(true);
      setStatusMessage('Actualizando rol...');
      await updateFamilyMemberRole({
        familyId: activeFamilyId,
        memberUserId: member.userId,
        role
      });
      setStatusMessage('Rol actualizado.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setMemberActionInProgress(false);
    }
  };

  const handleDeactivateMember = async (member: FamilyMember) => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y selecciona una familia.');
      return;
    }

    if (!canManageFamilyMembers) {
      setStatusMessage('Solo el pagador familiar puede administrar adultos.');
      return;
    }

    try {
      setMemberActionInProgress(true);
      setStatusMessage('Desactivando adulto...');
      await deactivateFamilyMember({
        familyId: activeFamilyId,
        memberUserId: member.userId
      });
      setStatusMessage('Adulto desactivado.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setMemberActionInProgress(false);
    }
  };

  const handleCreateEvent = async () => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y crea o une una familia.');
      return;
    }

    if (!hasEssentialAccess) {
      setStatusMessage('El servicio aun no confirma acceso Esencial para esta familia.');
      return;
    }

    if (!activeChildId) {
      setStatusMessage('Selecciona o crea un perfil de hijo antes de crear datos core.');
      return;
    }

    if (!eventTitle.trim()) {
      setStatusMessage('Escribe el titulo del evento.');
      return;
    }

    if (!isIsoDate(eventDate)) {
      setStatusMessage('La fecha debe usar formato YYYY-MM-DD.');
      return;
    }

    try {
      setCoreActionInProgress(true);
      setStatusMessage('Creando evento...');
      await createFamilyEvent({
        familyId: activeFamilyId,
        childId: activeChildId,
        title: eventTitle,
        date: eventDate,
        time: eventTime,
        location: eventLocation
      });
      setStatusMessage('Evento creado.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setCoreActionInProgress(false);
    }
  };

  const handleCreateExpense = async () => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y crea o une una familia.');
      return;
    }

    if (!hasEssentialAccess) {
      setStatusMessage('El servicio aun no confirma acceso Esencial para esta familia.');
      return;
    }

    if (!activeChildId) {
      setStatusMessage('Selecciona o crea un perfil de hijo antes de crear gastos.');
      return;
    }

    if (!expenseDescription.trim()) {
      setStatusMessage('Escribe la descripcion del gasto.');
      return;
    }

    const amountMXN = Number(expenseAmountMXN.replace(',', '.'));

    if (!Number.isFinite(amountMXN) || amountMXN <= 0) {
      setStatusMessage('Escribe un monto valido en MXN.');
      return;
    }

    try {
      setCoreActionInProgress(true);
      setStatusMessage('Creando gasto...');
      await createFamilyExpense({
        familyId: activeFamilyId,
        childId: activeChildId,
        description: expenseDescription,
        amountMXN
      });
      setStatusMessage('Gasto creado.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setCoreActionInProgress(false);
    }
  };

  const handleCreateAgreement = async () => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y crea o une una familia.');
      return;
    }

    if (!hasEssentialAccess) {
      setStatusMessage('El servicio aun no confirma acceso Esencial para esta familia.');
      return;
    }

    if (!activeChildId) {
      setStatusMessage('Selecciona o crea un perfil de hijo antes de crear acuerdos.');
      return;
    }

    if (!agreementAssigneeId) {
      setStatusMessage('Selecciona un adulto asignado.');
      return;
    }

    if (!agreementTitle.trim() || !agreementDescription.trim()) {
      setStatusMessage('Completa titulo y descripcion del acuerdo.');
      return;
    }

    try {
      setCoreActionInProgress(true);
      setStatusMessage('Creando solicitud...');
      await createAgreementRequest({
        familyId: activeFamilyId,
        childId: activeChildId,
        assignedToUserId: agreementAssigneeId,
        type: agreementType,
        title: agreementTitle,
        description: agreementDescription
      });
      setStatusMessage('Solicitud creada.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setCoreActionInProgress(false);
    }
  };

  const handleRespondToAgreement = async (
    agreement: AgreementRequest,
    status: AgreementResponseStatus
  ) => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y selecciona una familia.');
      return;
    }

    if (!hasEssentialAccess) {
      setStatusMessage('El servicio aun no confirma acceso Esencial para esta familia.');
      return;
    }

    if (agreement.assignedToUserId !== user.uid) {
      setStatusMessage('Solo la persona asignada puede responder esta solicitud.');
      return;
    }

    try {
      setStatusMessage('Actualizando solicitud...');
      await respondToAgreementRequest({
        familyId: activeFamilyId,
        agreementId: agreement.id,
        status
      });
      setStatusMessage('Solicitud actualizada.');
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handleStartSubscription = () => {
    if (!activeFamilyId) {
      setStatusMessage('Crea o une una familia antes de iniciar el trial.');
      return;
    }

    if (hasAiAccess) {
      setStatusMessage('La familia ya tiene Plus IA activo. No necesitas comprar otra suscripcion.');
      return;
    }

    if (hasEssentialAccess && !isCurrentUserPayer) {
      setStatusMessage('La familia ya tiene acceso activo. No necesitas pagar otra suscripcion.');
      return;
    }

    if (!revenueCatState.configuredForCurrentPlatform) {
      setStatusMessage(
        'Las compras dentro de la app aun no estan disponibles.'
      );
      return;
    }

    setStatusMessage(hasEssentialAccess
      ? 'Las compras estan listas, pero Plus IA aun no esta disponible.'
      : 'No hay planes disponibles para comprar en este momento.'
    );
  };

  const handlePurchasePackage = async (option: RevenueCatPackageOption) => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Crea o une una familia antes de comprar.');
      return;
    }

    const optionIsAvailable = availablePurchaseOptions.some(
      (availableOption) =>
        availableOption.id === option.id &&
        availableOption.offeringId === option.offeringId &&
        availableOption.productId === option.productId
    );

    if (!optionIsAvailable) {
      setStatusMessage('Esta compra no esta disponible para el estado actual de la familia.');
      return;
    }

    try {
      setPurchaseInProgress(true);
      setStatusMessage(`Abriendo compra de ${option.productId}...`);
      const result = await purchaseRevenueCatPackageForFamily(option, {
        familyId: activeFamilyId,
        userEmail: user.email,
        userId: user.uid
      });
      setStatusMessage(
        `Compra recibida para ${result.productIdentifier}. Esperando confirmacion del webhook para desbloquear la familia.`
      );
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setPurchaseInProgress(false);
    }
  };

  const handleRestorePurchases = async () => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Crea o une una familia antes de restaurar compras.');
      return;
    }

    try {
      setPurchaseInProgress(true);
      setStatusMessage('Restaurando compras...');
      const result = await restoreRevenueCatPurchases({
        familyId: activeFamilyId,
        userEmail: user.email,
        userId: user.uid
      });
      setStatusMessage(
        result.entitlements.length > 0
          ? 'Compras restauradas. Esperando sincronizacion del servicio.'
          : 'No se encontraron accesos activos para restaurar.'
      );
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setPurchaseInProgress(false);
    }
  };

  const handleGrantEmulatorAccess = async () => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Crea o une una familia antes de activar acceso local.');
      return;
    }

    try {
      setPurchaseInProgress(true);
      setStatusMessage('Activando Esencial local...');
      const result = await grantEmulatorEssentialAccess(activeFamilyId);
      setStatusMessage(
        `Esencial local activo hasta ${new Date(result.currentPeriodEndsAt).toLocaleDateString('es-MX')}.`
      );
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setPurchaseInProgress(false);
    }
  };

  const handlePrivacyRequest = async (type: PrivacyRequestType) => {
    if (!apiState.configured) {
      setStatusMessage('El servicio de privacidad aun no esta disponible.');
      return;
    }

    if (!user) {
      setStatusMessage('Primero inicia sesion para solicitar privacidad.');
      return;
    }

    try {
      setPrivacyActionInProgress(true);
      if (type === 'account_deletion') {
        if (!accountDeletionPassword) {
          setStatusMessage('Confirma tu password para solicitar eliminacion de cuenta.');
          return;
        }

        setStatusMessage('Reautenticando cuenta...');
        await reauthenticateEmailUser(user, accountDeletionPassword);
      }

      setStatusMessage('Registrando solicitud...');
      const result =
        type === 'account_deletion'
          ? await requestAccountDeletion({ activeFamilyId })
          : await requestDataExport({ activeFamilyId });
      const currentRequests = await getMyPrivacyRequests();
      setPrivacyRequests(currentRequests.requests);
      if (type === 'account_deletion') {
        setAccountDeletionPassword('');
      }
      setStatusMessage(
        type === 'account_deletion'
          ? `${privacyRequestLabel(result.type)} recibida. Folio: ${result.requestId}. Estado: ${privacyStatusLabel(result.status)}. Si tienes una suscripcion activa, cancelala tambien desde Apple o Google.`
          : `${privacyRequestLabel(result.type)} recibida. Folio: ${result.requestId}. Estado: ${privacyStatusLabel(result.status)}.`
      );
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setPrivacyActionInProgress(false);
    }
  };

  const handleUploadFamilyFile = async (folder: FamilyFileFolder) => {
    if (!user || !activeFamilyId) {
      setStatusMessage('Primero inicia sesion y crea o une una familia.');
      return;
    }

    if (!canManageActiveFamily) {
      setStatusMessage('Tu rol actual no puede subir archivos familiares.');
      return;
    }

    if (!hasEssentialAccess) {
      setStatusMessage('El servicio aun no confirma acceso Esencial para subir archivos.');
      return;
    }

    try {
      const result = await DocumentPicker.getDocumentAsync({
        copyToCacheDirectory: true,
        multiple: false,
        type: folder === FAMILY_FILE_FOLDERS.DIARY ? 'image/*' : ['image/*', 'application/pdf']
      });

      if (result.canceled || result.assets.length === 0) {
        return;
      }

      setFileUploadInProgress(true);
      setStatusMessage('Subiendo archivo familiar...');
      const uploaded = await uploadFamilyFile({
        asset: result.assets[0],
        createdByUserId: user.uid,
        familyId: activeFamilyId,
        folder
      });
      setStatusMessage(`Archivo subido: ${uploaded.displayName}.`);
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    } finally {
      setFileUploadInProgress(false);
    }
  };

  const handleOpenLegalLink = async (key: PublicLegalLinkKey) => {
    const url = getPublicLegalUrl(key);

    if (!url) {
      setStatusMessage('Las paginas legales aun no estan disponibles desde la app.');
      return;
    }

    try {
      await Linking.openURL(url);
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  const handleOpenSubscriptionManagement = async () => {
    const url =
      Platform.OS === 'android'
        ? GOOGLE_PLAY_SUBSCRIPTIONS_URL
        : APPLE_SUBSCRIPTIONS_URL;

    try {
      await Linking.openURL(url);
    } catch (error) {
      setStatusMessage(getErrorMessage(error));
    }
  };

  return (
    <SafeAreaView style={styles.safeArea}>
      <ScrollView contentContainerStyle={[styles.container, { width: contentWidth }]}>
        <View style={styles.header}>
          <Text style={styles.eyebrow}>Crianza compartida</Text>
          <Text style={styles.title}>CoParenting MX</Text>
          <Text style={styles.subtitle}>
            Calendario, gastos y acuerdos familiares.
          </Text>
        </View>

        {showTechnicalStatus && (
          <View style={styles.grid}>
            <StatusCard
              label="API VPS"
              value={apiState.configured ? statusCopy.ready : statusCopy.pending}
              tone={apiState.configured ? 'ready' : 'pending'}
              detail={
                apiState.configured
                  ? 'Backend Hostinger listo para auth, familias y archivos.'
                  : `${apiState.missingKeys.length} variables por configurar.`
              }
            />
            <StatusCard
              label="RevenueCat"
              value={billingStatus}
              tone={billingStatus === statusCopy.ready ? 'ready' : 'pending'}
              detail={
                revenueCatState.configuredForCurrentPlatform
                  ? `Configurado para ${revenueCatState.platform}.`
                  : 'Sin claves de iOS/Android en el entorno.'
              }
            />
            <StatusCard
              label="Familia activa"
              value={
                isLoadingActiveFamily
                  ? 'Cargando'
                  : activeFamilyId
                    ? 'Seleccionada'
                    : 'Pendiente'
              }
              tone={activeFamilyId ? 'ready' : 'pending'}
              detail={
                activeFamilyId
                  ? 'La app recordara esta familia por usuario.'
                  : 'Crea o unete a una familia para continuar.'
              }
            />
          </View>
        )}

        <Section title="Planes">
          {SUBSCRIPTION_PLANS.filter((plan) => isPlusIaLaunchEnabled || !plan.includesAi).map((plan) => (
            <View key={plan.id} style={styles.planCard}>
              <View>
                <Text style={styles.planName}>{plan.displayName}</Text>
                <Text style={styles.planDescription}>{plan.description}</Text>
              </View>
              <Text style={styles.price}>{plan.priceLabel}</Text>
              <Text style={styles.meta}>{plan.trialDays} dias gratis por familia</Text>
            </View>
          ))}
          {!isPlusIaLaunchEnabled && (
            <Text style={styles.statusDetail}>
              El plan superior queda preparado para una fase posterior; el lanzamiento v1 usa Esencial.
            </Text>
          )}
        </Section>

        {showTechnicalStatus && (
          <Section title="Entitlements">
            <View style={styles.entitlementRow}>
              <Text style={styles.entitlementText}>{ENTITLEMENTS.ESSENTIAL_ACCESS}</Text>
              <Text style={styles.entitlementLabel}>Core</Text>
            </View>
            {(isPlusIaLaunchEnabled || hasAiAccess) && (
              <View style={styles.entitlementRow}>
                <Text style={styles.entitlementText}>{ENTITLEMENTS.AI_ACCESS}</Text>
                <Text style={styles.entitlementLabel}>Plus IA</Text>
              </View>
            )}
          </Section>
        )}

        <Section title="Suscripcion familiar">
          <StatusCard
            label="Estado"
            value={isLoadingSubscription ? 'Cargando' : subscription.status}
            tone={
              subscription.status === SUBSCRIPTION_STATUS.ACTIVE ||
              subscription.status === SUBSCRIPTION_STATUS.TRIALING
                ? 'ready'
                : 'pending'
            }
            detail={
              activePlan
                ? `${activePlan.displayName} ${formatPeriodEnd(subscription.currentPeriodEndsAt)}`
                : 'Sin plan confirmado por el servicio.'
            }
          />
          <View style={styles.accessGrid}>
            <AccessPill label="Core Esencial" enabled={hasEssentialAccess} />
            {(isPlusIaLaunchEnabled || hasAiAccess) && (
              <AccessPill label="Plus IA" enabled={hasAiAccess} />
            )}
          </View>
          {subscriptionError && (
            <Text style={styles.warningText}>{subscriptionError}</Text>
          )}
          {!hasEssentialAccess && (
            <Text style={styles.statusDetail}>
              Sin acceso Esencial, calendario, gastos y acuerdos quedan bloqueados.
            </Text>
          )}
          {isLoadingPackages && (
            <Text style={styles.statusDetail}>Buscando planes disponibles...</Text>
          )}
          {subscriptionGuidance && (
            <Text style={styles.statusDetail}>{subscriptionGuidance}</Text>
          )}
          {availablePurchaseOptions.length > 0 ? (
            availablePurchaseOptions.map((option) => (
              <PurchaseOption
                key={`${option.offeringId}:${option.id}:${option.productId}`}
                option={option}
                disabled={purchaseInProgress}
                onPress={() => handlePurchasePackage(option)}
              />
            ))
          ) : (
            <ActionButton
              label={subscriptionActionLabel}
              onPress={handleStartSubscription}
              disabled={
                !activeFamilyId ||
                isLoadingPackages ||
                hasAiAccess ||
                (hasEssentialAccess && !isCurrentUserPayer)
              }
            />
          )}
          <ActionButton
            label="Restaurar compras"
            onPress={handleRestorePurchases}
            disabled={
              !activeFamilyId ||
              billingStatus !== statusCopy.ready ||
              purchaseInProgress
            }
            variant="secondary"
          />
          <ActionButton
            label="Gestionar suscripcion"
            onPress={handleOpenSubscriptionManagement}
            variant="secondary"
          />
          <ActionButton
            label="Activar Esencial local"
            onPress={handleGrantEmulatorAccess}
            disabled={!user || !activeFamilyId || hasEssentialAccess || purchaseInProgress}
            variant="secondary"
          />
        </Section>

        <Section title="Perfiles de hijos">
          {!activeFamilyId && (
            <Text style={styles.statusDetail}>
              Crea o unete a una familia para ver los perfiles reales.
            </Text>
          )}
          {activeFamilyId && activeChildren.length === 0 && (
            <Text style={styles.statusDetail}>
              No hay perfiles activos todavia. Los hijos son perfiles, no usuarios de app en v1.
            </Text>
          )}
          {activeChildren.map((child) => (
            <ChildProfileRow
              key={child.id}
              child={child}
              selected={child.id === activeChildId}
              onPress={() => setActiveChildId(child.id)}
            />
          ))}
          {activeFamilyId && (
            <>
              <Field
                label="Nuevo perfil"
                value={newChildName}
                onChangeText={setNewChildName}
                placeholder="Nombre del menor"
              />
              <ActionButton
                label="Agregar perfil"
                onPress={handleCreateChildProfile}
                disabled={!user || !canManageActiveFamily || !newChildName.trim()}
              />
            </>
          )}
        </Section>

        <Section title="Adultos autorizados">
          {!activeFamilyId && (
            <Text style={styles.statusDetail}>
              Los adultos autorizados apareceran cuando exista familia activa.
            </Text>
          )}
          {familyMembers.map((member) => {
            const canManageMember =
              canManageFamilyMembers &&
              member.isActive &&
              member.userId !== user?.uid &&
              member.role !== FAMILY_ROLES.PAYER;

            return (
              <View key={member.id} style={styles.memberCard}>
                <View style={styles.memberRow}>
                  <View style={styles.memberInfo}>
                    <Text style={styles.childName}>{member.displayName}</Text>
                    <Text style={styles.meta}>
                      {roleLabel(member.role)} {member.userId === user?.uid ? '- tu cuenta' : ''}
                    </Text>
                  </View>
                  <Text style={[styles.memberState, member.isActive ? styles.ready : styles.pending]}>
                    {member.isActive ? 'Activo' : 'Inactivo'}
                  </Text>
                </View>
                {canManageMember && (
                  <View style={styles.memberActions}>
                    {manageableMemberRoles
                      .filter((role) => role !== member.role)
                      .map((role) => (
                        <ActionButton
                          key={role}
                          label={shortRoleLabel(role)}
                          onPress={() => handleUpdateMemberRole(member, role)}
                          disabled={memberActionInProgress}
                          variant="secondary"
                        />
                      ))}
                    <ActionButton
                      label="Baja"
                      onPress={() => handleDeactivateMember(member)}
                      disabled={memberActionInProgress}
                      variant="secondary"
                    />
                  </View>
                )}
              </View>
            );
          })}
        </Section>

        <Section title="Acceso">
          <View style={styles.modeRow}>
            <ActionButton
              label="Registro"
              onPress={() => setAuthMode('register')}
              variant={authMode === 'register' ? 'primary' : 'secondary'}
            />
            <ActionButton
              label="Login"
              onPress={() => setAuthMode('signIn')}
              variant={authMode === 'signIn' ? 'primary' : 'secondary'}
            />
          </View>

          {authMode === 'register' && (
            <Field
              label="Nombre"
              value={displayName}
              onChangeText={setDisplayName}
              placeholder="Mama, Papa o Tutor"
            />
          )}
          <Field
            label="Email"
            value={email}
            onChangeText={setEmail}
            placeholder="correo@ejemplo.com"
            keyboardType="email-address"
          />
          <Field
            label="Password"
            value={password}
            onChangeText={setPassword}
            placeholder="Minimo 8 caracteres"
            secureTextEntry
          />
          <ActionButton
            label={authMode === 'register' ? 'Crear cuenta' : 'Entrar'}
            onPress={handleAuth}
            disabled={!apiState.configured}
          />
          {authMode === 'signIn' && (
            <ActionButton
              label="Recuperar password"
              onPress={handlePasswordReset}
              disabled={!apiState.configured || !email.trim()}
              variant="secondary"
            />
          )}
          {user && (
            <ActionButton label="Cerrar sesion" onPress={handleSignOut} variant="secondary" />
          )}
        </Section>

        <Section title="Privacidad y soporte">
          <Text style={styles.statusDetail}>
            Exportacion y eliminacion se inician desde la app y quedan en cola
            del servicio para revisar datos compartidos, suscripcion y auditoria.
          </Text>
          <Text style={styles.statusDetail}>
            La eliminacion de cuenta no cancela automaticamente una suscripcion
            de Apple o Google; gestion tambien disponible en la seccion de
            suscripcion familiar.
          </Text>
          {!publicLegalState.configured && (
            <Text style={styles.warningText}>
              Las paginas legales aun no estan configuradas para abrir desde la app.
            </Text>
          )}
          <View style={styles.compactList}>
            {privacyRequests.length === 0 && (
              <Text style={styles.statusDetail}>
                No hay solicitudes de privacidad abiertas para esta cuenta.
              </Text>
            )}
            {privacyRequests.map((request) => (
              <PrivacyRequestRow key={request.requestId} request={request} />
            ))}
          </View>
          {user && (
            <Field
              label="Password para eliminar cuenta"
              value={accountDeletionPassword}
              onChangeText={setAccountDeletionPassword}
              placeholder="Confirma tu password"
              secureTextEntry
            />
          )}
          <View style={styles.modeRow}>
            <ActionButton
              label="Exportar datos"
              onPress={() => handlePrivacyRequest('data_export')}
              disabled={!user || !apiState.configured || privacyActionInProgress}
              variant="secondary"
            />
            <ActionButton
              label="Eliminar cuenta"
              onPress={() => handlePrivacyRequest('account_deletion')}
              disabled={
                !user ||
                !apiState.configured ||
                privacyActionInProgress ||
                !accountDeletionPassword.trim()
              }
              variant="secondary"
            />
          </View>
          <View style={styles.legalGrid}>
            <ActionButton
              label="Privacidad"
              onPress={() => handleOpenLegalLink('privacy')}
              variant="secondary"
            />
            <ActionButton
              label="Terminos"
              onPress={() => handleOpenLegalLink('terms')}
              variant="secondary"
            />
          </View>
          <View style={styles.legalGrid}>
            <ActionButton
              label="Eliminar datos"
              onPress={() => handleOpenLegalLink('deleteAccount')}
              variant="secondary"
            />
            <ActionButton
              label="Soporte"
              onPress={() => handleOpenLegalLink('support')}
              variant="secondary"
            />
          </View>
        </Section>

        <Section title="Crear o unirse a familia">
          <Text style={styles.statusDetail}>
            {user
              ? `Sesion: ${user.email ?? user.uid}`
              : 'Inicia sesion para crear una familia o usar un codigo de invitacion.'}
          </Text>
          <Field
            label="Nombre de la familia"
            value={familyName}
            onChangeText={setFamilyName}
            placeholder="Familia de Sofia"
          />
          <Field
            label="Primer hijo"
            value={childName}
            onChangeText={setChildName}
            placeholder="Nombre del menor"
          />
          <ActionButton
            label="Crear familia y codigo"
            onPress={handleCreateFamily}
            disabled={!user}
          />
          <Field
            label="Codigo de invitacion"
            value={inviteCode}
            onChangeText={setInviteCode}
            placeholder="ABC123"
            autoCapitalize="characters"
          />
          <ActionButton
            label="Unirse con codigo"
            onPress={handleJoinFamily}
            disabled={!user || !inviteCode.trim()}
            variant="secondary"
          />
          {activeFamilyId && (
            <Text style={styles.meta}>familyId: {activeFamilyId}</Text>
          )}
          {generatedInviteCode && (
            <Text style={styles.inviteCode}>Codigo: {generatedInviteCode}</Text>
          )}
        </Section>

        <Section title="Funciones esenciales">
          <View style={styles.grid}>
            <StatusCard label="Eventos" value={String(eventCount)} detail="Calendario familiar" />
            <StatusCard label="Gastos" value={String(expenseCount)} detail="Balance y comprobantes" />
            <StatusCard label="Acuerdos" value={String(agreementCount)} detail="Solicitudes estructuradas" />
          </View>
          {!hasEssentialAccess && (
            <Text style={styles.warningText}>
              Se requiere acceso Esencial confirmado para crear datos familiares.
            </Text>
          )}
          {!activeChildId && (
            <Text style={styles.warningText}>
              Selecciona un perfil de hijo activo.
            </Text>
          )}

          <View style={styles.formBlock}>
            <Text style={styles.subsectionTitle}>Evento</Text>
            <Field
              label="Titulo"
              value={eventTitle}
              onChangeText={setEventTitle}
              placeholder="Cita escolar"
            />
            <Field
              label="Fecha"
              value={eventDate}
              onChangeText={setEventDate}
              placeholder="YYYY-MM-DD"
            />
            <Field
              label="Hora"
              value={eventTime}
              onChangeText={setEventTime}
              placeholder="16:00"
            />
            <Field
              label="Lugar"
              value={eventLocation}
              onChangeText={setEventLocation}
              placeholder="Escuela"
            />
            <ActionButton
              label="Crear evento"
              onPress={handleCreateEvent}
              disabled={!user || !activeFamilyId || !activeChildId || !hasEssentialAccess || coreActionInProgress}
            />
            <View style={styles.compactList}>
              {familyEvents.length === 0 && (
                <Text style={styles.statusDetail}>
                  Aun no hay eventos familiares registrados.
                </Text>
              )}
              {familyEvents.slice(0, 3).map((event) => (
                <FamilyEventRow
                  key={event.id}
                  event={event}
                  childName={childNameFor(event.childId, childProfiles)}
                />
              ))}
            </View>
          </View>

          <View style={styles.formBlock}>
            <Text style={styles.subsectionTitle}>Gasto</Text>
            <Field
              label="Descripcion"
              value={expenseDescription}
              onChangeText={setExpenseDescription}
              placeholder="Material escolar"
            />
            <Field
              label="Monto MXN"
              value={expenseAmountMXN}
              onChangeText={setExpenseAmountMXN}
              keyboardType="decimal-pad"
              placeholder="250"
            />
            <ActionButton
              label="Crear gasto"
              onPress={handleCreateExpense}
              disabled={!user || !activeFamilyId || !activeChildId || !hasEssentialAccess || coreActionInProgress}
            />
            <View style={styles.compactList}>
              {familyExpenses.length === 0 && (
                <Text style={styles.statusDetail}>
                  Aun no hay gastos familiares registrados.
                </Text>
              )}
              {familyExpenses.slice(0, 3).map((expense) => (
                <FamilyExpenseRow
                  key={expense.id}
                  expense={expense}
                  childName={childNameFor(expense.childId, childProfiles)}
                  paidByName={memberNameFor(expense.paidByUserId, familyMembers, user?.uid)}
                />
              ))}
            </View>
          </View>

          <View style={styles.formBlock}>
            <Text style={styles.subsectionTitle}>Centro de Acuerdos</Text>
            <View style={styles.segmentRow}>
              {agreementTypes.map((type) => (
                <ActionButton
                  key={type}
                  label={shortAgreementTypeLabel(type)}
                  onPress={() => setAgreementType(type)}
                  variant={agreementType === type ? 'primary' : 'secondary'}
                />
              ))}
            </View>
            <Field
              label="Titulo"
              value={agreementTitle}
              onChangeText={setAgreementTitle}
              placeholder="Confirmar ajuste de horario"
            />
            <Field
              label="Descripcion"
              value={agreementDescription}
              onChangeText={setAgreementDescription}
              placeholder="Propuesta concreta"
              multiline
            />
            <Text style={styles.fieldLabel}>Asignado a</Text>
            <View style={styles.segmentRow}>
              {activeAdultMembers.map((member) => (
                <ActionButton
                  key={member.userId}
                  label={member.userId === user?.uid ? 'Yo' : member.displayName}
                  onPress={() => setAgreementAssigneeId(member.userId)}
                  variant={agreementAssigneeId === member.userId ? 'primary' : 'secondary'}
                />
              ))}
            </View>
            <ActionButton
              label="Crear solicitud"
              onPress={handleCreateAgreement}
              disabled={
                !user ||
                !activeFamilyId ||
                !activeChildId ||
                !hasEssentialAccess ||
                !agreementAssigneeId ||
                coreActionInProgress
              }
            />
          </View>

          <View style={styles.agreementList}>
            {agreementRequests.length === 0 && (
              <Text style={styles.statusDetail}>
                Aun no hay solicitudes del Centro de Acuerdos.
              </Text>
            )}
            {agreementRequests.slice(0, 4).map((agreement) => (
              <AgreementRequestRow
                key={agreement.id}
                agreement={agreement}
                childName={childNameFor(agreement.childId, childProfiles)}
                canRespond={
                  hasEssentialAccess &&
                  agreement.status === AGREEMENT_STATUS.PENDING &&
                  agreement.assignedToUserId === user?.uid
                }
                onRespond={(status) => handleRespondToAgreement(agreement, status)}
              />
            ))}
          </View>
        </Section>

        <Section title="Archivos familiares">
          <Text style={styles.statusDetail}>
            Sube recibos, documentos o fotos del diario. Storage valida rol,
            suscripcion, tipo de archivo y limite de 10 MB.
          </Text>
          {!hasEssentialAccess && (
            <Text style={styles.warningText}>
              Necesitas acceso Esencial confirmado para subir archivos.
            </Text>
          )}
          <View style={styles.legalGrid}>
            <ActionButton
              label="Subir recibo"
              onPress={() => handleUploadFamilyFile(FAMILY_FILE_FOLDERS.RECEIPTS)}
              disabled={!user || !activeFamilyId || !canManageActiveFamily || !hasEssentialAccess || fileUploadInProgress}
              variant="secondary"
            />
            <ActionButton
              label="Subir documento"
              onPress={() => handleUploadFamilyFile(FAMILY_FILE_FOLDERS.DOCS)}
              disabled={!user || !activeFamilyId || !canManageActiveFamily || !hasEssentialAccess || fileUploadInProgress}
              variant="secondary"
            />
          </View>
          <ActionButton
            label="Subir foto diario"
            onPress={() => handleUploadFamilyFile(FAMILY_FILE_FOLDERS.DIARY)}
            disabled={!user || !activeFamilyId || !canManageActiveFamily || !hasEssentialAccess || fileUploadInProgress}
            variant="secondary"
          />
          <View style={styles.agreementList}>
            {familyFiles.length === 0 && (
              <Text style={styles.statusDetail}>
                Aun no hay archivos familiares registrados.
              </Text>
            )}
            {familyFiles.map((file) => (
              <FamilyFileRow key={file.id} file={file} />
            ))}
          </View>
        </Section>

        {statusMessage && (
          <View style={styles.messageBox}>
            <Text style={styles.messageText}>{statusMessage}</Text>
          </View>
        )}
      </ScrollView>
    </SafeAreaView>
  );
}

type StatusCardProps = {
  label: string;
  value: string;
  detail: string;
  tone?: 'ready' | 'pending' | 'neutral';
};

function StatusCard({ label, value, detail, tone = 'neutral' }: StatusCardProps) {
  const valueStyle =
    tone === 'ready'
      ? styles.ready
      : tone === 'pending'
        ? styles.pending
        : styles.neutral;

  return (
    <View style={styles.statusCard}>
      <Text style={styles.statusLabel}>{label}</Text>
      <Text style={[styles.statusValue, valueStyle]}>{value}</Text>
      <Text style={styles.statusDetail}>{detail}</Text>
    </View>
  );
}

type AccessPillProps = {
  label: string;
  enabled: boolean;
};

function AccessPill({ label, enabled }: AccessPillProps) {
  return (
    <View style={[styles.accessPill, enabled ? styles.accessPillOn : styles.accessPillOff]}>
      <Text style={[styles.accessPillText, enabled ? styles.accessTextOn : styles.accessTextOff]}>
        {label}
      </Text>
      <Text style={[styles.accessState, enabled ? styles.accessTextOn : styles.accessTextOff]}>
        {enabled ? 'Activo' : 'No'}
      </Text>
    </View>
  );
}

type PurchaseOptionProps = {
  option: RevenueCatPackageOption;
  disabled: boolean;
  onPress: () => void;
};

function PurchaseOption({ option, disabled, onPress }: PurchaseOptionProps) {
  return (
    <View style={styles.purchaseOption}>
      <View style={styles.purchaseInfo}>
        <Text style={styles.planName}>{option.title || option.productId}</Text>
        <Text style={styles.planDescription}>
          {option.description || 'Suscripcion familiar mensual'}
        </Text>
        <Text style={styles.meta}>
          {option.planId ?? 'plan_desconocido'} - {option.subscriptionPeriod ?? 'periodo store'}
        </Text>
      </View>
      <ActionButton
        label={`Comprar ${option.priceLabel}`}
        onPress={onPress}
        disabled={disabled}
      />
    </View>
  );
}

type ChildProfileRowProps = {
  child: ChildProfile;
  selected: boolean;
  onPress: () => void;
};

function ChildProfileRow({ child, selected, onPress }: ChildProfileRowProps) {
  return (
    <Pressable
      onPress={onPress}
      style={[styles.childRow, selected && styles.selectedChildRow]}
    >
      <View style={styles.avatar}>
        <Text style={styles.avatarText}>{child.avatarLabel}</Text>
      </View>
      <View style={styles.memberInfo}>
        <Text style={styles.childName}>{child.displayName}</Text>
        <Text style={styles.meta}>
          {selected ? 'Perfil activo' : 'Tocar para seleccionar'} - no usuario en v1
        </Text>
      </View>
    </Pressable>
  );
}

type FamilyEventRowProps = {
  event: FamilyEvent;
  childName: string;
};

function FamilyEventRow({ event, childName }: FamilyEventRowProps) {
  return (
    <View style={styles.summaryCard}>
      <View style={styles.agreementHeader}>
        <View style={styles.memberInfo}>
          <Text style={styles.agreementTitle}>{event.title}</Text>
          <Text style={styles.meta}>
            {childName} - {formatEventSchedule(event)}
          </Text>
        </View>
        <Text style={styles.statusBadge}>{eventStatusLabel(event.status)}</Text>
      </View>
      {event.location && (
        <Text style={styles.statusDetail}>{event.location}</Text>
      )}
    </View>
  );
}

type FamilyExpenseRowProps = {
  expense: FamilyExpense;
  childName: string;
  paidByName: string;
};

function FamilyExpenseRow({
  expense,
  childName,
  paidByName
}: FamilyExpenseRowProps) {
  return (
    <View style={styles.summaryCard}>
      <View style={styles.agreementHeader}>
        <View style={styles.memberInfo}>
          <Text style={styles.agreementTitle}>{expense.description}</Text>
          <Text style={styles.meta}>
            {childName} - registrado por {paidByName}
          </Text>
        </View>
        <Text style={styles.amountText}>{formatMXN(expense.amountMXN)}</Text>
      </View>
      <Text style={styles.statusBadge}>{expenseStatusLabel(expense.status)}</Text>
    </View>
  );
}

type AgreementRequestRowProps = {
  agreement: AgreementRequest;
  childName: string;
  canRespond: boolean;
  onRespond: (status: AgreementResponseStatus) => void;
};

function AgreementRequestRow({
  agreement,
  childName,
  canRespond,
  onRespond
}: AgreementRequestRowProps) {
  return (
    <View style={styles.agreementCard}>
      <View style={styles.agreementHeader}>
        <View style={styles.memberInfo}>
          <Text style={styles.agreementTitle}>{agreement.title}</Text>
          <Text style={styles.meta}>{childName} - {agreementTypeLabel(agreement.type)}</Text>
        </View>
        <Text style={styles.statusBadge}>{agreementStatusLabel(agreement.status)}</Text>
      </View>
      <Text style={styles.statusDetail}>{agreement.description}</Text>
      {agreement.status === AGREEMENT_STATUS.PENDING && (
        <View style={styles.agreementActions}>
          <ActionButton
            label="Aceptar"
            onPress={() => onRespond(AGREEMENT_STATUS.ACCEPTED)}
            disabled={!canRespond}
          />
          <ActionButton
            label="Contra"
            onPress={() => onRespond(AGREEMENT_STATUS.COUNTERED)}
            disabled={!canRespond}
            variant="secondary"
          />
          <ActionButton
            label="Rechazar"
            onPress={() => onRespond(AGREEMENT_STATUS.DECLINED)}
            disabled={!canRespond}
            variant="secondary"
          />
        </View>
      )}
    </View>
  );
}

type FamilyFileRowProps = {
  file: FamilyFileRecord;
};

function FamilyFileRow({ file }: FamilyFileRowProps) {
  return (
    <View style={styles.agreementCard}>
      <View style={styles.agreementHeader}>
        <View style={styles.memberInfo}>
          <Text style={styles.agreementTitle}>{file.displayName}</Text>
          <Text style={styles.meta}>
            {familyFileFolderLabel(file.folder)} - {formatFileSize(file.size)}
          </Text>
        </View>
        <Text style={styles.statusBadge}>{file.contentType}</Text>
      </View>
      <Text style={styles.statusDetail}>{file.storagePath}</Text>
    </View>
  );
}

type PrivacyRequestRowProps = {
  request: PrivacyRequestResult;
};

function PrivacyRequestRow({ request }: PrivacyRequestRowProps) {
  return (
    <View style={styles.summaryCard}>
      <View style={styles.agreementHeader}>
        <View style={styles.memberInfo}>
          <Text style={styles.agreementTitle}>{privacyRequestLabel(request.type)}</Text>
          <Text style={styles.meta}>Folio: {request.requestId}</Text>
        </View>
        <Text style={styles.statusBadge}>{privacyStatusLabel(request.status)}</Text>
      </View>
    </View>
  );
}

type SectionProps = {
  title: string;
  children: ReactNode;
};

function Section({ title, children }: SectionProps) {
  return (
    <View style={styles.section}>
      <Text style={styles.sectionTitle}>{title}</Text>
      {children}
    </View>
  );
}

type FieldProps = ComponentProps<typeof TextInput> & {
  label: string;
};

function Field({ label, ...props }: FieldProps) {
  return (
    <View style={styles.field}>
      <Text style={styles.fieldLabel}>{label}</Text>
      <TextInput
        {...props}
        autoCorrect={false}
        placeholderTextColor="#94A3B8"
        style={styles.input}
      />
    </View>
  );
}

type ActionButtonProps = {
  label: string;
  onPress: () => void;
  disabled?: boolean;
  variant?: 'primary' | 'secondary';
};

function ActionButton({
  label,
  onPress,
  disabled = false,
  variant = 'primary'
}: ActionButtonProps) {
  const isPrimary = variant === 'primary';

  return (
    <Pressable
      disabled={disabled}
      onPress={onPress}
      style={[
        styles.actionButton,
        isPrimary ? styles.primaryAction : styles.secondaryAction,
        disabled && styles.disabledAction
      ]}
    >
      <Text
        style={[
          styles.actionButtonText,
          isPrimary ? styles.primaryActionText : styles.secondaryActionText,
          disabled && styles.disabledActionText
        ]}
      >
        {label}
      </Text>
    </Pressable>
  );
}

function getErrorMessage(error: unknown) {
  const authMessage = getAuthErrorMessage(error);

  if (authMessage) {
    return authMessage;
  }

  if (error instanceof Error) {
    return error.message;
  }

  return 'Ocurrio un error inesperado.';
}

function getAuthErrorMessage(error: unknown) {
  const code =
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    typeof error.code === 'string'
      ? error.code
      : null;

  const messages: Record<string, string> = {
    'auth/email-already-in-use': 'Ese email ya esta registrado. Usa Login o recupera tu password.',
    'auth/invalid-credential': 'Email o password incorrectos.',
    'auth/invalid-email': 'Escribe un email valido.',
    'auth/missing-password': 'Escribe tu password.',
    'auth/too-many-requests': 'Demasiados intentos. Espera unos minutos e intenta de nuevo.',
    'auth/user-not-found': 'No existe una cuenta con ese email.',
    'auth/weak-password': 'Usa un password mas seguro, minimo 8 caracteres.',
    'auth/wrong-password': 'Email o password incorrectos.'
  };

  return code ? messages[code] ?? null : null;
}

function formatPeriodEnd(value: string | null) {
  if (!value) {
    return '';
  }

  return `hasta ${new Date(value).toLocaleDateString('es-MX')}`;
}

function isManagerRole(role: FamilyRole) {
  const managerRoles: FamilyRole[] = [
    FAMILY_ROLES.PAYER,
    FAMILY_ROLES.CO_PARENT,
    FAMILY_ROLES.GUARDIAN
  ];

  return managerRoles.includes(role);
}

function roleLabel(role: FamilyRole) {
  const labels: Record<FamilyRole, string> = {
    [FAMILY_ROLES.PAYER]: 'Pagador',
    [FAMILY_ROLES.CO_PARENT]: 'Co-padre/madre',
    [FAMILY_ROLES.GUARDIAN]: 'Tutor',
    [FAMILY_ROLES.VIEWER]: 'Vista limitada'
  };

  return labels[role];
}

function shortRoleLabel(role: Exclude<FamilyRole, 'payer'>) {
  const labels: Record<Exclude<FamilyRole, 'payer'>, string> = {
    [FAMILY_ROLES.CO_PARENT]: 'Co-padre',
    [FAMILY_ROLES.GUARDIAN]: 'Tutor',
    [FAMILY_ROLES.VIEWER]: 'Vista'
  };

  return labels[role];
}

function childNameFor(childId: string, children: ChildProfile[]) {
  return children.find((child) => child.id === childId)?.displayName ?? 'Perfil pendiente';
}

function memberNameFor(
  memberUserId: string,
  members: FamilyMember[],
  currentUserId?: string
) {
  if (memberUserId && memberUserId === currentUserId) {
    return 'ti';
  }

  return members.find((member) => member.userId === memberUserId)?.displayName ?? 'adulto pendiente';
}

function formatEventSchedule(event: FamilyEvent) {
  const date = event.date || 'fecha pendiente';

  return event.time ? `${date} ${event.time}` : date;
}

function formatMXN(amount: number) {
  return new Intl.NumberFormat('es-MX', {
    currency: 'MXN',
    maximumFractionDigits: 2,
    minimumFractionDigits: 0,
    style: 'currency'
  }).format(amount);
}

function eventStatusLabel(status: FamilyEvent['status']) {
  const labels: Record<FamilyEvent['status'], string> = {
    [EVENT_STATUS.CONFIRMED]: 'Confirmado',
    [EVENT_STATUS.PLANNING]: 'Planeando',
    [EVENT_STATUS.CANCELED]: 'Cancelado'
  };

  return labels[status];
}

function expenseStatusLabel(status: FamilyExpense['status']) {
  const labels: Record<FamilyExpense['status'], string> = {
    [EXPENSE_STATUS.PENDING]: 'Pendiente',
    [EXPENSE_STATUS.SETTLED]: 'Liquidado',
    [EXPENSE_STATUS.DISPUTED]: 'Disputado'
  };

  return labels[status];
}

function agreementTypeLabel(type: AgreementRequest['type']) {
  const labels: Record<AgreementRequest['type'], string> = {
    schedule_change: 'Cambio de horario',
    expense_review: 'Revision de gasto',
    document_request: 'Documento requerido'
  };

  return labels[type];
}

function shortAgreementTypeLabel(type: AgreementRequest['type']) {
  const labels: Record<AgreementRequest['type'], string> = {
    schedule_change: 'Horario',
    expense_review: 'Gasto',
    document_request: 'Documento'
  };

  return labels[type];
}

function agreementStatusLabel(status: AgreementRequest['status']) {
  const labels: Record<AgreementRequest['status'], string> = {
    [AGREEMENT_STATUS.PENDING]: 'Pendiente',
    [AGREEMENT_STATUS.ACCEPTED]: 'Aceptado',
    [AGREEMENT_STATUS.COUNTERED]: 'Contrapropuesta',
    [AGREEMENT_STATUS.DECLINED]: 'Rechazado'
  };

  return labels[status];
}

function formatFileSize(size: number) {
  if (size >= 1024 * 1024) {
    return `${(size / (1024 * 1024)).toFixed(1)} MB`;
  }

  return `${Math.max(1, Math.round(size / 1024))} KB`;
}

function isIsoDate(value: string) {
  return /^\d{4}-\d{2}-\d{2}$/.test(value);
}

function filterAvailablePurchaseOptions(input: {
  hasAiAccess: boolean;
  hasEssentialAccess: boolean;
  isCurrentUserPayer: boolean;
  isPlusIaLaunchEnabled: boolean;
  options: RevenueCatPackageOption[];
}) {
  const visibleOptions = input.options.filter((option) =>
    option.planId === 'essential_monthly' ||
    (input.isPlusIaLaunchEnabled && option.planId === 'plus_ia_monthly')
  );

  if (input.hasAiAccess) {
    return [];
  }

  if (!input.hasEssentialAccess) {
    return visibleOptions;
  }

  if (!input.isCurrentUserPayer) {
    return [];
  }

  return input.isPlusIaLaunchEnabled
    ? visibleOptions.filter((option) => option.planId === 'plus_ia_monthly')
    : [];
}

function getSubscriptionActionLabel(input: {
  hasAiAccess: boolean;
  hasEssentialAccess: boolean;
  isCurrentUserPayer: boolean;
  isPlusIaLaunchEnabled: boolean;
}) {
  if (input.hasAiAccess) {
    return 'Plus IA activo';
  }

  if (input.hasEssentialAccess) {
    if (!input.isCurrentUserPayer || !input.isPlusIaLaunchEnabled) {
      return 'Acceso familiar activo';
    }

    return 'Cambiar a Plus IA';
  }

  return 'Iniciar trial o comprar';
}

function getSubscriptionGuidance(input: {
  hasAiAccess: boolean;
  hasEssentialAccess: boolean;
  isCurrentUserPayer: boolean;
  isPlusIaLaunchEnabled: boolean;
}) {
  if (input.hasAiAccess) {
    return 'La familia ya tiene el plan superior. No se muestra otra compra para evitar duplicados.';
  }

  if (!input.isPlusIaLaunchEnabled) {
    return 'Lanzamiento v1: Familiar Esencial primero. El plan superior queda oculto hasta revision legal y de seguridad.';
  }

  if (input.hasEssentialAccess && !input.isCurrentUserPayer) {
    return 'Esta familia ya tiene acceso. Como adulto autorizado, puedes usar la app sin pagar otra suscripcion.';
  }

  if (input.hasEssentialAccess && input.isCurrentUserPayer) {
    return 'Esencial esta activo. Plus IA solo se mostrara cuando este disponible para upgrade.';
  }

  return null;
}

function privacyRequestLabel(type: PrivacyRequestType) {
  const labels: Record<PrivacyRequestType, string> = {
    account_deletion: 'Solicitud de eliminacion',
    data_export: 'Solicitud de exportacion'
  };

  return labels[type];
}

function privacyStatusLabel(status: PrivacyRequestStatus) {
  const labels: Record<PrivacyRequestStatus, string> = {
    completed: 'completada',
    in_review: 'en revision',
    pending: 'pendiente',
    rejected: 'rechazada'
  };

  return labels[status];
}

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: '#F7FAFC'
  },
  container: {
    alignItems: 'stretch',
    alignSelf: 'center',
    gap: 18,
    padding: 20,
    paddingBottom: 40
  },
  header: {
    gap: 8,
    paddingTop: 12
  },
  eyebrow: {
    color: '#2563EB',
    fontSize: 13,
    fontWeight: '800',
    textTransform: 'uppercase'
  },
  title: {
    color: '#0F172A',
    fontSize: 30,
    fontWeight: '900',
    lineHeight: 34
  },
  subtitle: {
    color: '#475569',
    fontSize: 16,
    lineHeight: 23
  },
  grid: {
    gap: 12
  },
  statusCard: {
    alignSelf: 'stretch',
    backgroundColor: '#FFFFFF',
    borderColor: '#E2E8F0',
    borderRadius: 12,
    borderWidth: 1,
    gap: 6,
    padding: 16
  },
  statusLabel: {
    color: '#64748B',
    fontSize: 13,
    fontWeight: '700'
  },
  statusValue: {
    fontSize: 22,
    fontWeight: '900'
  },
  ready: {
    color: '#047857'
  },
  pending: {
    color: '#B45309'
  },
  neutral: {
    color: '#334155'
  },
  statusDetail: {
    color: '#475569',
    flexShrink: 1,
    fontSize: 14,
    lineHeight: 20
  },
  formBlock: {
    borderColor: '#E2E8F0',
    borderRadius: 10,
    borderWidth: 1,
    gap: 10,
    padding: 12
  },
  subsectionTitle: {
    color: '#0F172A',
    fontSize: 15,
    fontWeight: '900'
  },
  section: {
    alignSelf: 'stretch',
    backgroundColor: '#FFFFFF',
    borderColor: '#E2E8F0',
    borderRadius: 12,
    borderWidth: 1,
    gap: 12,
    padding: 16
  },
  sectionTitle: {
    color: '#0F172A',
    fontSize: 18,
    fontWeight: '900'
  },
  planCard: {
    alignSelf: 'stretch',
    borderColor: '#E2E8F0',
    borderRadius: 10,
    borderWidth: 1,
    gap: 8,
    padding: 14
  },
  planName: {
    color: '#0F172A',
    fontSize: 16,
    fontWeight: '900'
  },
  planDescription: {
    color: '#475569',
    fontSize: 14,
    lineHeight: 20,
    marginTop: 2
  },
  price: {
    color: '#1D4ED8',
    fontSize: 20,
    fontWeight: '900'
  },
  meta: {
    color: '#64748B',
    fontSize: 13
  },
  entitlementRow: {
    alignItems: 'center',
    borderColor: '#E2E8F0',
    borderRadius: 10,
    borderWidth: 1,
    flexDirection: 'row',
    justifyContent: 'space-between',
    padding: 12
  },
  entitlementText: {
    color: '#0F172A',
    fontFamily: 'monospace',
    fontSize: 13,
    fontWeight: '700'
  },
  entitlementLabel: {
    color: '#2563EB',
    fontSize: 13,
    fontWeight: '800'
  },
  accessGrid: {
    gap: 10
  },
  accessPill: {
    alignItems: 'center',
    borderRadius: 10,
    borderWidth: 1,
    flexDirection: 'row',
    gap: 10,
    justifyContent: 'space-between',
    paddingHorizontal: 12,
    paddingVertical: 10
  },
  accessPillOn: {
    backgroundColor: '#ECFDF5',
    borderColor: '#A7F3D0'
  },
  accessPillOff: {
    backgroundColor: '#F8FAFC',
    borderColor: '#CBD5E1'
  },
  accessPillText: {
    flexShrink: 1,
    fontSize: 14,
    fontWeight: '900'
  },
  accessState: {
    fontSize: 12,
    fontWeight: '800',
    textTransform: 'uppercase'
  },
  accessTextOn: {
    color: '#047857'
  },
  accessTextOff: {
    color: '#64748B'
  },
  warningText: {
    color: '#B45309',
    fontSize: 13,
    fontWeight: '700',
    lineHeight: 19
  },
  purchaseOption: {
    borderColor: '#CBD5E1',
    borderRadius: 10,
    borderWidth: 1,
    gap: 12,
    padding: 12
  },
  purchaseInfo: {
    gap: 4
  },
  childRow: {
    alignItems: 'center',
    borderColor: '#E2E8F0',
    borderRadius: 10,
    borderWidth: 1,
    flexDirection: 'row',
    gap: 12,
    padding: 12
  },
  selectedChildRow: {
    backgroundColor: '#ECFDF5',
    borderColor: '#86EFAC'
  },
  avatar: {
    alignItems: 'center',
    backgroundColor: '#DBEAFE',
    borderRadius: 20,
    height: 40,
    justifyContent: 'center',
    width: 40
  },
  avatarText: {
    color: '#1D4ED8',
    fontSize: 18,
    fontWeight: '900'
  },
  childName: {
    color: '#0F172A',
    fontSize: 16,
    fontWeight: '900'
  },
  memberCard: {
    borderColor: '#E2E8F0',
    borderRadius: 10,
    borderWidth: 1,
    gap: 10,
    padding: 12
  },
  memberRow: {
    alignItems: 'center',
    flexDirection: 'row',
    gap: 12,
    justifyContent: 'space-between'
  },
  memberActions: {
    gap: 8
  },
  memberInfo: {
    flex: 1,
    gap: 3
  },
  memberState: {
    fontSize: 12,
    fontWeight: '900',
    textTransform: 'uppercase'
  },
  agreementList: {
    gap: 10
  },
  compactList: {
    gap: 8,
    marginTop: 2
  },
  summaryCard: {
    backgroundColor: '#F8FAFC',
    borderColor: '#CBD5E1',
    borderRadius: 10,
    borderWidth: 1,
    gap: 8,
    padding: 12
  },
  agreementCard: {
    borderColor: '#CBD5E1',
    borderRadius: 10,
    borderWidth: 1,
    gap: 10,
    padding: 12
  },
  agreementHeader: {
    alignItems: 'flex-start',
    flexDirection: 'row',
    gap: 10,
    justifyContent: 'space-between'
  },
  agreementTitle: {
    color: '#0F172A',
    fontSize: 15,
    fontWeight: '900'
  },
  statusBadge: {
    backgroundColor: '#EEF2FF',
    borderColor: '#C7D2FE',
    borderRadius: 8,
    borderWidth: 1,
    color: '#1D4ED8',
    fontSize: 11,
    fontWeight: '900',
    overflow: 'hidden',
    paddingHorizontal: 8,
    paddingVertical: 5,
    textTransform: 'uppercase'
  },
  amountText: {
    color: '#047857',
    fontSize: 15,
    fontWeight: '900'
  },
  agreementActions: {
    gap: 8
  },
  segmentRow: {
    gap: 8
  },
  modeRow: {
    gap: 10
  },
  legalGrid: {
    gap: 10
  },
  field: {
    gap: 6
  },
  fieldLabel: {
    color: '#334155',
    fontSize: 13,
    fontWeight: '800'
  },
  input: {
    backgroundColor: '#F8FAFC',
    borderColor: '#CBD5E1',
    borderRadius: 10,
    borderWidth: 1,
    color: '#0F172A',
    fontSize: 15,
    paddingHorizontal: 12,
    paddingVertical: 12
  },
  actionButton: {
    alignItems: 'center',
    borderRadius: 12,
    flex: 1,
    paddingHorizontal: 14,
    paddingVertical: 14
  },
  primaryAction: {
    backgroundColor: '#2563EB'
  },
  secondaryAction: {
    backgroundColor: '#EEF2FF',
    borderColor: '#C7D2FE',
    borderWidth: 1
  },
  disabledAction: {
    backgroundColor: '#E2E8F0',
    borderColor: '#E2E8F0'
  },
  actionButtonText: {
    fontSize: 15,
    fontWeight: '900'
  },
  primaryActionText: {
    color: '#FFFFFF'
  },
  secondaryActionText: {
    color: '#1D4ED8'
  },
  disabledActionText: {
    color: '#64748B'
  },
  inviteCode: {
    color: '#0F172A',
    fontFamily: 'monospace',
    fontSize: 18,
    fontWeight: '900'
  },
  messageBox: {
    backgroundColor: '#FFFBEB',
    borderColor: '#FDE68A',
    borderRadius: 12,
    borderWidth: 1,
    padding: 14
  },
  messageText: {
    color: '#92400E',
    fontSize: 14,
    fontWeight: '700',
    lineHeight: 20
  }
});
