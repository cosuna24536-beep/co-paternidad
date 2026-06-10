import {
  EMPTY_FAMILY_SUBSCRIPTION,
  type FamilySubscription
} from '../../domain/subscriptions';
import { apiRequest, subscribeWithPolling } from '../api/client';

type FamilySnapshot = {
  subscription?: FamilySubscription;
};

export function subscribeFamilySubscription(
  familyId: string,
  onChange: (subscription: FamilySubscription) => void,
  onError: (error: Error) => void
) {
  return subscribeWithPolling(async () => {
    const result = await apiRequest<FamilySnapshot>(`/families/${familyId}`);

    onChange(result.subscription ?? {
      ...EMPTY_FAMILY_SUBSCRIPTION,
      familyId
    });
  }, onError);
}

export async function grantEmulatorEssentialAccess(familyId: string) {
  return {
    currentPeriodEndsAt: new Date(Date.now() + 14 * 24 * 60 * 60 * 1000).toISOString(),
    entitlements: ['essential_access'] as const,
    familyId,
    planId: 'essential_monthly' as const,
    status: 'trialing' as const
  };
}
