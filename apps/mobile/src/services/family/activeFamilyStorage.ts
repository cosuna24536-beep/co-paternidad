import AsyncStorage from '@react-native-async-storage/async-storage';

const ACTIVE_FAMILY_KEY_PREFIX = '@coparentingmx:activeFamilyId';

function storageKey(userId: string) {
  return `${ACTIVE_FAMILY_KEY_PREFIX}:${userId}`;
}

function normalizeId(value: string | null | undefined) {
  const trimmed = value?.trim();

  return trimmed && trimmed.length <= 128 ? trimmed : null;
}

export async function getStoredActiveFamilyId(userId: string) {
  const normalizedUserId = normalizeId(userId);

  if (!normalizedUserId) {
    return null;
  }

  return normalizeId(await AsyncStorage.getItem(storageKey(normalizedUserId)));
}

export async function setStoredActiveFamilyId(userId: string, familyId: string) {
  const normalizedUserId = normalizeId(userId);
  const normalizedFamilyId = normalizeId(familyId);

  if (!normalizedUserId || !normalizedFamilyId) {
    return;
  }

  await AsyncStorage.setItem(storageKey(normalizedUserId), normalizedFamilyId);
}

export async function clearStoredActiveFamilyId(userId: string) {
  const normalizedUserId = normalizeId(userId);

  if (!normalizedUserId) {
    return;
  }

  await AsyncStorage.removeItem(storageKey(normalizedUserId));
}
