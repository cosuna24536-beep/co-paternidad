import { useCallback, useEffect, useState } from 'react';

import {
  clearStoredActiveFamilyId,
  getStoredActiveFamilyId,
  setStoredActiveFamilyId
} from '../services/family/activeFamilyStorage';
import {
  getUserProfile,
  setUserActiveFamilyId
} from '../services/user/userProfileRepository';

type UseActiveFamilyOptions = {
  apiConfigured: boolean;
  userId: string | null;
};

export function useActiveFamily({ apiConfigured, userId }: UseActiveFamilyOptions) {
  const [activeFamilyId, setActiveFamilyIdState] = useState<string | null>(null);
  const [isLoadingActiveFamily, setIsLoadingActiveFamily] = useState(false);

  useEffect(() => {
    let isMounted = true;

    async function loadActiveFamily() {
      if (!userId) {
        setActiveFamilyIdState(null);
        return;
      }

      setIsLoadingActiveFamily(true);

      try {
        const localFamilyId = await getStoredActiveFamilyId(userId);

        if (localFamilyId) {
          if (isMounted) {
            setActiveFamilyIdState(localFamilyId);
          }
          return;
        }

        if (apiConfigured) {
          const profile = await getUserProfile(userId);

          if (profile?.activeFamilyId) {
            await setStoredActiveFamilyId(userId, profile.activeFamilyId);

            if (isMounted) {
              setActiveFamilyIdState(profile.activeFamilyId);
            }
          }
        }
      } finally {
        if (isMounted) {
          setIsLoadingActiveFamily(false);
        }
      }
    }

    loadActiveFamily().catch(() => {
      if (isMounted) {
        setIsLoadingActiveFamily(false);
      }
    });

    return () => {
      isMounted = false;
    };
  }, [apiConfigured, userId]);

  const setActiveFamilyId = useCallback(
    async (familyId: string | null) => {
      if (!userId) {
        setActiveFamilyIdState(null);
        return;
      }

      setActiveFamilyIdState(familyId);

      if (familyId) {
        await setStoredActiveFamilyId(userId, familyId);
      } else {
        await clearStoredActiveFamilyId(userId);
      }

      if (apiConfigured) {
        await setUserActiveFamilyId(userId, familyId);
      }
    },
    [apiConfigured, userId]
  );

  return {
    activeFamilyId,
    isLoadingActiveFamily,
    setActiveFamilyId
  };
}
