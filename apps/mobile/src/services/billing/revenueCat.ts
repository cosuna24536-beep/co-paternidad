import Purchases, {
  LOG_LEVEL,
  type CustomerInfo,
  type PurchasesPackage
} from 'react-native-purchases';

import { getRevenueCatApiKey } from '../../config/revenueCat';
import {
  ENTITLEMENTS,
  SUBSCRIPTION_PLANS,
  type Entitlement,
  type SubscriptionPlan
} from '../../domain/subscriptions';

export type RevenueCatConfigurationResult =
  | { configured: true }
  | { configured: false; reason: 'missing_api_key' | 'missing_app_user_id' };

let configuredAppUserId: string | null = null;

export type RevenueCatPackageOption = {
  id: string;
  offeringId: string;
  productId: string;
  title: string;
  description: string;
  priceLabel: string;
  subscriptionPeriod: string | null;
  planId: SubscriptionPlan['id'] | null;
  package: PurchasesPackage;
};

export function configureRevenueCat(appUserId?: string): RevenueCatConfigurationResult {
  const apiKey = getRevenueCatApiKey();
  const normalizedAppUserId = appUserId?.trim();

  if (!apiKey) {
    return {
      configured: false,
      reason: 'missing_api_key'
    };
  }

  if (!normalizedAppUserId) {
    return {
      configured: false,
      reason: 'missing_app_user_id'
    };
  }

  Purchases.setLogLevel(
    process.env.NODE_ENV === 'production' ? LOG_LEVEL.WARN : LOG_LEVEL.VERBOSE
  );
  Purchases.configure({
    apiKey,
    appUserID: normalizedAppUserId
  });
  configuredAppUserId = normalizedAppUserId;

  return { configured: true };
}

export async function configureRevenueCatForFamily(
  familyId: string
): Promise<RevenueCatConfigurationResult> {
  const apiKey = getRevenueCatApiKey();
  const normalizedFamilyId = familyId.trim();

  if (!apiKey) {
    return {
      configured: false,
      reason: 'missing_api_key'
    };
  }

  if (!normalizedFamilyId) {
    return {
      configured: false,
      reason: 'missing_app_user_id'
    };
  }

  Purchases.setLogLevel(
    process.env.NODE_ENV === 'production' ? LOG_LEVEL.WARN : LOG_LEVEL.VERBOSE
  );

  const alreadyConfigured = await Purchases.isConfigured().catch(() => false);

  if (!alreadyConfigured) {
    Purchases.configure({
      apiKey,
      appUserID: normalizedFamilyId
    });
    configuredAppUserId = normalizedFamilyId;
    return { configured: true };
  }

  if (configuredAppUserId !== normalizedFamilyId) {
    await Purchases.logIn(normalizedFamilyId);
    configuredAppUserId = normalizedFamilyId;
  }

  return { configured: true };
}

export function extractActiveEntitlements(customerInfo: CustomerInfo): Entitlement[] {
  const active = customerInfo.entitlements.active;
  const entitlements: Entitlement[] = [];

  if (active[ENTITLEMENTS.ESSENTIAL_ACCESS]) {
    entitlements.push(ENTITLEMENTS.ESSENTIAL_ACCESS);
  }

  if (active[ENTITLEMENTS.AI_ACCESS]) {
    entitlements.push(ENTITLEMENTS.AI_ACCESS);
  }

  return entitlements;
}

export async function getRevenueCatEntitlements() {
  const customerInfo = await Purchases.getCustomerInfo();

  return {
    customerInfo,
    entitlements: extractActiveEntitlements(customerInfo)
  };
}

export async function getRevenueCatPackageOptions() {
  const offerings = await Purchases.getOfferings();
  const currentOffering = offerings.current;

  if (!currentOffering) {
    return {
      offeringId: null,
      packages: [] as RevenueCatPackageOption[]
    };
  }

  return {
    offeringId: currentOffering.identifier,
    packages: currentOffering.availablePackages.map((purchasePackage) =>
      mapPackageOption(currentOffering.identifier, purchasePackage)
    )
  };
}

export async function purchaseRevenueCatPackage(option: RevenueCatPackageOption) {
  const result = await Purchases.purchasePackage(option.package);

  return {
    productIdentifier: result.productIdentifier,
    customerInfo: result.customerInfo,
    entitlements: extractActiveEntitlements(result.customerInfo)
  };
}

export async function purchaseRevenueCatPackageForFamily(
  option: RevenueCatPackageOption,
  context: RevenueCatBillingContext
) {
  await setBillingContextAttributes(context);
  const result = await Purchases.purchasePackage(option.package);

  return {
    productIdentifier: result.productIdentifier,
    customerInfo: result.customerInfo,
    entitlements: extractActiveEntitlements(result.customerInfo)
  };
}

export async function restoreRevenueCatPurchases(context?: RevenueCatBillingContext) {
  if (context) {
    await setBillingContextAttributes(context);
  }

  const customerInfo = await Purchases.restorePurchases();

  return {
    customerInfo,
    entitlements: extractActiveEntitlements(customerInfo)
  };
}

export type RevenueCatBillingContext = {
  familyId: string;
  userEmail?: string | null;
  userId: string;
};

async function setBillingContextAttributes(context: RevenueCatBillingContext) {
  const attributes: Record<string, string> = {
    coparenting_family_id: context.familyId,
    coparenting_purchaser_uid: context.userId
  };

  if (context.userEmail) {
    attributes.coparenting_purchaser_email = context.userEmail;
  }

  await Purchases.setAttributes(attributes);
}

function mapPackageOption(
  offeringId: string,
  purchasePackage: PurchasesPackage
): RevenueCatPackageOption {
  return {
    id: purchasePackage.identifier,
    offeringId,
    productId: purchasePackage.product.identifier,
    title: purchasePackage.product.title,
    description: purchasePackage.product.description,
    priceLabel: purchasePackage.product.priceString,
    subscriptionPeriod: purchasePackage.product.subscriptionPeriod,
    planId: inferPlanId(purchasePackage.product.identifier),
    package: purchasePackage
  };
}

function inferPlanId(productId: string): SubscriptionPlan['id'] | null {
  return (
    SUBSCRIPTION_PLANS.find((plan) =>
      [plan.id, plan.productIds.apple, plan.productIds.google].some((id) =>
        productId.includes(id)
      )
    )?.id ?? null
  );
}
