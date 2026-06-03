export const ENTITLEMENTS = {
  ESSENTIAL_ACCESS: 'essential_access',
  AI_ACCESS: 'ai_access'
};

export const SUBSCRIPTION_STATUS = {
  TRIALING: 'trialing',
  ACTIVE: 'active',
  PAST_DUE: 'past_due',
  CANCELED: 'canceled',
  EXPIRED: 'expired'
};

export const FAMILY_ROLES = {
  PAYER: 'payer',
  CO_PARENT: 'coParent',
  GUARDIAN: 'guardian',
  VIEWER: 'viewer'
};

export const SUBSCRIPTION_PLANS = [
  {
    id: 'essential_monthly',
    displayName: 'Familiar Esencial',
    shortName: 'Esencial',
    priceLabel: '$99 MXN/mes',
    monthlyPriceMXN: 99,
    trialDays: 14,
    storeLevel: 2,
    productIds: {
      apple: 'essential_monthly',
      google: 'essential_monthly'
    },
    entitlements: [ENTITLEMENTS.ESSENTIAL_ACCESS],
    includesAi: false,
    description: 'Todas las funciones core para coordinar calendario, gastos y acuerdos.',
    features: [
      'Calendario y eventos compartidos',
      'Gastos, recibos y balance familiar',
      'Centro de Acuerdos con solicitudes estructuradas',
      'Documentos básicos, notificaciones y auditoría'
    ]
  },
  {
    id: 'plus_ia_monthly',
    displayName: 'Familiar Plus IA',
    shortName: 'Plus IA',
    priceLabel: '$149 MXN/mes',
    monthlyPriceMXN: 149,
    trialDays: 14,
    storeLevel: 1,
    productIds: {
      apple: 'plus_ia_monthly',
      google: 'plus_ia_monthly'
    },
    entitlements: [ENTITLEMENTS.ESSENTIAL_ACCESS, ENTITLEMENTS.AI_ACCESS],
    includesAi: true,
    description: 'Funciones core más asistencia para redactar propuestas neutrales.',
    features: [
      'Todo lo incluido en Familiar Esencial',
      'Reescritura neutral de propuestas',
      'Resumen de acuerdos pendientes',
      'Sugerencias de contrapropuesta con confirmación humana'
    ]
  }
];

function demoEndDate(daysFromNow) {
  return new Date(Date.now() + daysFromNow * 24 * 60 * 60 * 1000).toISOString().split('T')[0];
}

export const DEFAULT_FAMILY_SUBSCRIPTION = {
  familyId: 'family_demo_001',
  payerUserId: 'user_mama',
  planId: 'essential_monthly',
  status: SUBSCRIPTION_STATUS.TRIALING,
  trialEndsAt: demoEndDate(14),
  currentPeriodEndsAt: demoEndDate(14),
  store: 'prototype',
  renewalLabel: '14 dias gratis, luego $99 MXN/mes'
};

export const FAMILY_MEMBERS = [
  {
    id: 'user_mama',
    name: 'Mama',
    role: FAMILY_ROLES.PAYER,
    relationship: 'Madre',
    accessLabel: 'Paga y administra la suscripcion familiar'
  },
  {
    id: 'user_papa',
    name: 'Papa',
    role: FAMILY_ROLES.CO_PARENT,
    relationship: 'Padre',
    accessLabel: 'Acceso completo sin pagar otra suscripcion'
  },
  {
    id: 'user_abogada',
    name: 'Lic. Rivera',
    role: FAMILY_ROLES.VIEWER,
    relationship: 'Apoyo legal',
    accessLabel: 'Vista limitada y auditable'
  }
];

export function getSubscriptionPlan(planId) {
  return SUBSCRIPTION_PLANS.find((plan) => plan.id === planId) ?? SUBSCRIPTION_PLANS[0];
}

export function getEntitlements(subscription) {
  if (!subscription) {
    return [];
  }

  const activeStatuses = [
    SUBSCRIPTION_STATUS.TRIALING,
    SUBSCRIPTION_STATUS.ACTIVE,
    SUBSCRIPTION_STATUS.CANCELED
  ];

  if (!activeStatuses.includes(subscription.status)) {
    return [];
  }

  return getSubscriptionPlan(subscription.planId).entitlements;
}

export function hasEntitlement(subscription, entitlement) {
  return getEntitlements(subscription).includes(entitlement);
}

export function getSubscriptionStatusLabel(status) {
  const labels = {
    [SUBSCRIPTION_STATUS.TRIALING]: 'Prueba activa',
    [SUBSCRIPTION_STATUS.ACTIVE]: 'Activa',
    [SUBSCRIPTION_STATUS.PAST_DUE]: 'Pago pendiente',
    [SUBSCRIPTION_STATUS.CANCELED]: 'Cancelada, con acceso hasta el fin del periodo',
    [SUBSCRIPTION_STATUS.EXPIRED]: 'Expirada'
  };

  return labels[status] ?? 'Sin suscripcion';
}

export function createPrototypeSubscription(planId, payerUserId = 'user_mama') {
  const plan = getSubscriptionPlan(planId);

  return {
    ...DEFAULT_FAMILY_SUBSCRIPTION,
    payerUserId,
    planId: plan.id,
    status: SUBSCRIPTION_STATUS.TRIALING,
    renewalLabel: `14 dias gratis, luego ${plan.priceLabel}`
  };
}
