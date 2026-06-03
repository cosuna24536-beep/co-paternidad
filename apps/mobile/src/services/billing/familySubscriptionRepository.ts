import { doc, onSnapshot, type DocumentData } from 'firebase/firestore';
import { httpsCallable } from 'firebase/functions';

import {
  EMPTY_FAMILY_SUBSCRIPTION,
  ENTITLEMENTS,
  SUBSCRIPTION_PLANS,
  SUBSCRIPTION_STATUS,
  type Entitlement,
  type FamilySubscription,
  type SubscriptionPlan,
  type SubscriptionStatus
} from '../../domain/subscriptions';
import { FirebaseNotConfiguredError } from '../firebase/errors';
import { getFirebaseServices } from '../firebase/client';

const planIds = SUBSCRIPTION_PLANS.map((plan) => plan.id);
const statusValues = Object.values(SUBSCRIPTION_STATUS);
const entitlementValues = Object.values(ENTITLEMENTS);
const storeValues = ['apple', 'google', 'revenuecat', 'prototype'] as const;

function requireServices() {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  return services;
}

function requireDb() {
  return requireServices().db;
}

export function subscribeFamilySubscription(
  familyId: string,
  onChange: (subscription: FamilySubscription) => void,
  onError: (error: Error) => void
 ) {
  const db = requireDb();
  const subscriptionRef = doc(db, 'families', familyId, 'subscriptions', 'current');

  return onSnapshot(
    subscriptionRef,
    (snapshot) => {
      if (!snapshot.exists()) {
        onChange({
          ...EMPTY_FAMILY_SUBSCRIPTION,
          familyId
        });
        return;
      }

      onChange(mapSubscriptionDocument(familyId, snapshot.data()));
    },
    onError
  );
}

export async function grantEmulatorEssentialAccess(familyId: string) {
  const services = requireServices();
  const callable = httpsCallable<
    { familyId: string },
    {
      currentPeriodEndsAt: number;
      entitlements: ['essential_access'];
      familyId: string;
      planId: 'essential_monthly';
      status: 'trialing';
    }
  >(services.functions, 'grantEmulatorEssentialAccess');
  const result = await callable({ familyId });

  return result.data;
}

function mapSubscriptionDocument(
  familyId: string,
  data: DocumentData
): FamilySubscription {
  return {
    familyId,
    payerUserId: readString(data.payerUserId),
    planId: readPlanId(data.planId),
    status: readStatus(data.status),
    store: readStore(data.store),
    currentPeriodEndsAt: readDate(data.currentPeriodEndsAt),
    entitlements: readEntitlements(data.entitlements)
  };
}

function readString(value: unknown) {
  return typeof value === 'string' && value.trim() ? value : null;
}

function readPlanId(value: unknown): SubscriptionPlan['id'] | null {
  return typeof value === 'string' && planIds.includes(value as SubscriptionPlan['id'])
    ? (value as SubscriptionPlan['id'])
    : null;
}

function readStatus(value: unknown): SubscriptionStatus {
  return typeof value === 'string' && statusValues.includes(value as SubscriptionStatus)
    ? (value as SubscriptionStatus)
    : SUBSCRIPTION_STATUS.NONE;
}

function readStore(value: unknown): FamilySubscription['store'] {
  return typeof value === 'string' && storeValues.includes(value as (typeof storeValues)[number])
    ? (value as FamilySubscription['store'])
    : null;
}

function readEntitlements(value: unknown): Entitlement[] {
  if (!Array.isArray(value)) {
    return [];
  }

  return value.filter(
    (entitlement): entitlement is Entitlement =>
      typeof entitlement === 'string' &&
      entitlementValues.includes(entitlement as Entitlement)
  );
}

function readDate(value: unknown) {
  if (!value) {
    return null;
  }

  if (typeof value === 'string') {
    return value;
  }

  if (typeof value === 'number') {
    return new Date(value).toISOString();
  }

  if (
    typeof value === 'object' &&
    'toDate' in value &&
    typeof value.toDate === 'function'
  ) {
    return value.toDate().toISOString();
  }

  return null;
}
