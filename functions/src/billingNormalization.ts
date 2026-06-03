export type PlanId = 'essential_monthly' | 'plus_ia_monthly';
export type Entitlement = 'essential_access' | 'ai_access';
export type SubscriptionStatus =
  | 'trialing'
  | 'active'
  | 'past_due'
  | 'canceled'
  | 'expired'
  | 'none';

const ACTIVE_BILLING_EVENTS = new Set([
  'INITIAL_PURCHASE',
  'RENEWAL',
  'UNCANCELLATION',
  'NON_RENEWING_PURCHASE',
  'PRODUCT_CHANGE'
]);
const INACTIVE_BILLING_EVENTS = new Set(['EXPIRATION', 'BILLING_ISSUE']);
const ENTITLEMENTS: Entitlement[] = ['essential_access', 'ai_access'];

export function normalizePlanId(productId: string | null | undefined): PlanId | null {
  if (!productId) {
    return null;
  }

  if (productId.includes('plus_ia_monthly')) {
    return 'plus_ia_monthly';
  }

  if (productId.includes('essential_monthly')) {
    return 'essential_monthly';
  }

  return null;
}

export function normalizeEntitlements(
  entitlementIds: string[] | null | undefined
): Entitlement[] {
  if (!entitlementIds) {
    return [];
  }

  return ENTITLEMENTS.filter((entitlement) => entitlementIds.includes(entitlement));
}

export function normalizeSubscriptionStatus(eventType: string): SubscriptionStatus {
  if (ACTIVE_BILLING_EVENTS.has(eventType)) {
    return 'active';
  }

  if (INACTIVE_BILLING_EVENTS.has(eventType)) {
    return eventType === 'BILLING_ISSUE' ? 'past_due' : 'expired';
  }

  if (eventType === 'CANCELLATION') {
    return 'canceled';
  }

  console.warn(`[billingNormalization] Unknown RevenueCat event type: ${eventType}`);
  return 'none';
}
