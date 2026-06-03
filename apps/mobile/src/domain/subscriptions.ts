export const ENTITLEMENTS = {
  ESSENTIAL_ACCESS: 'essential_access',
  AI_ACCESS: 'ai_access'
} as const;

export type Entitlement = (typeof ENTITLEMENTS)[keyof typeof ENTITLEMENTS];

export const SUBSCRIPTION_STATUS = {
  TRIALING: 'trialing',
  ACTIVE: 'active',
  PAST_DUE: 'past_due',
  CANCELED: 'canceled',
  EXPIRED: 'expired',
  NONE: 'none'
} as const;

export type SubscriptionStatus =
  (typeof SUBSCRIPTION_STATUS)[keyof typeof SUBSCRIPTION_STATUS];

export type SubscriptionPlan = {
  id: 'essential_monthly' | 'plus_ia_monthly';
  displayName: string;
  shortName: string;
  priceLabel: string;
  monthlyPriceMXN: number;
  trialDays: number;
  storeLevel: number;
  productIds: {
    apple: string;
    google: string;
  };
  entitlements: Entitlement[];
  includesAi: boolean;
  description: string;
};

export const SUBSCRIPTION_PLANS: SubscriptionPlan[] = [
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
    description: 'Calendario, gastos, documentos basicos y Centro de Acuerdos.'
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
    description: 'Todo Esencial mas asistencia de redaccion neutral.'
  }
];

export type FamilySubscription = {
  familyId: string;
  payerUserId: string | null;
  planId: SubscriptionPlan['id'] | null;
  status: SubscriptionStatus;
  store: 'apple' | 'google' | 'revenuecat' | 'prototype' | null;
  currentPeriodEndsAt: string | null;
  entitlements: Entitlement[];
};

export const EMPTY_FAMILY_SUBSCRIPTION: FamilySubscription = {
  familyId: '',
  payerUserId: null,
  planId: null,
  status: SUBSCRIPTION_STATUS.NONE,
  store: null,
  currentPeriodEndsAt: null,
  entitlements: []
};

export function getSubscriptionPlan(planId: SubscriptionPlan['id'] | null) {
  return SUBSCRIPTION_PLANS.find((plan) => plan.id === planId) ?? null;
}

export function hasEntitlement(
  subscription: Pick<FamilySubscription, 'entitlements'>,
  entitlement: Entitlement
) {
  return subscription.entitlements.includes(entitlement);
}

export function hasUsableEntitlement(
  subscription: Pick<
    FamilySubscription,
    'currentPeriodEndsAt' | 'entitlements' | 'status'
  >,
  entitlement: Entitlement,
  now = new Date()
) {
  const statusAllowsAccess =
    subscription.status === SUBSCRIPTION_STATUS.ACTIVE ||
    subscription.status === SUBSCRIPTION_STATUS.TRIALING ||
    (
      subscription.status === SUBSCRIPTION_STATUS.CANCELED &&
      hasFuturePeriodEnd(subscription.currentPeriodEndsAt, now)
    );

  return statusAllowsAccess && hasEntitlement(subscription, entitlement);
}

function hasFuturePeriodEnd(value: string | null, now: Date) {
  if (!value) {
    return false;
  }

  const expiresAt = new Date(value);

  return Number.isFinite(expiresAt.getTime()) && expiresAt > now;
}
