import { apiRequest } from '../api/client';

export type UserProfile = {
  activeFamilyId: string | null;
  updatedAt?: unknown;
};

export async function getUserProfile(_userId: string): Promise<UserProfile | null> {
  const result = await apiRequest<{ activeFamilyId: string | null }>('/me');

  return {
    activeFamilyId: result.activeFamilyId
  };
}

export async function setUserActiveFamilyId(_userId: string, familyId: string | null) {
  await apiRequest('/me/active-family', {
    body: JSON.stringify({ familyId }),
    method: 'PATCH'
  });
}
