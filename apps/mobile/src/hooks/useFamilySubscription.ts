import { useEffect, useMemo, useState } from 'react';

import {
  EMPTY_FAMILY_SUBSCRIPTION,
  ENTITLEMENTS,
  SUBSCRIPTION_STATUS,
  hasUsableEntitlement,
  type FamilySubscription
} from '../domain/subscriptions';
import { subscribeFamilySubscription } from '../services/billing/familySubscriptionRepository';

type UseFamilySubscriptionOptions = {
  familyId: string | null;
  apiConfigured: boolean;
};

export function useFamilySubscription({
  familyId,
  apiConfigured
}: UseFamilySubscriptionOptions) {
  const [subscription, setSubscription] = useState<FamilySubscription>({
    ...EMPTY_FAMILY_SUBSCRIPTION,
    familyId: familyId ?? ''
  });
  const [isLoadingSubscription, setIsLoadingSubscription] = useState(false);
  const [subscriptionError, setSubscriptionError] = useState<string | null>(null);

  useEffect(() => {
    if (!familyId) {
      setSubscription({
        ...EMPTY_FAMILY_SUBSCRIPTION,
        familyId: ''
      });
      setIsLoadingSubscription(false);
      setSubscriptionError(null);
      return;
    }

    if (!apiConfigured) {
      setSubscription({
        ...EMPTY_FAMILY_SUBSCRIPTION,
        familyId
      });
      setIsLoadingSubscription(false);
      setSubscriptionError('El servicio de suscripcion aun no esta disponible.');
      return;
    }

    setIsLoadingSubscription(true);
    setSubscriptionError(null);

    return subscribeFamilySubscription(
      familyId,
      (nextSubscription) => {
        setSubscription(nextSubscription);
        setIsLoadingSubscription(false);
      },
      (error) => {
        setSubscription({
          ...EMPTY_FAMILY_SUBSCRIPTION,
          familyId
        });
        setSubscriptionError(error.message);
        setIsLoadingSubscription(false);
      }
    );
  }, [familyId, apiConfigured]);

  const gates = useMemo(
    () => ({
      hasEssentialAccess:
        hasUsableEntitlement(subscription, ENTITLEMENTS.ESSENTIAL_ACCESS),
      hasAiAccess:
        hasUsableEntitlement(subscription, ENTITLEMENTS.AI_ACCESS)
    }),
    [subscription]
  );

  return {
    subscription,
    isLoadingSubscription,
    subscriptionError,
    ...gates
  };
}
