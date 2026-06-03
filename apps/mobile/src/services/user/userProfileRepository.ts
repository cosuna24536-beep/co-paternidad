import { doc, getDoc, serverTimestamp, setDoc } from 'firebase/firestore';

import { FirebaseNotConfiguredError } from '../firebase/errors';
import { getFirebaseServices } from '../firebase/client';

export type UserProfile = {
  activeFamilyId: string | null;
  updatedAt?: unknown;
};

function requireDb() {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  return services.db;
}

export async function getUserProfile(userId: string): Promise<UserProfile | null> {
  const db = requireDb();
  const snapshot = await getDoc(doc(db, 'users', userId));

  if (!snapshot.exists()) {
    return null;
  }

  const data = snapshot.data();

  return {
    activeFamilyId:
      typeof data.activeFamilyId === 'string' && data.activeFamilyId.trim()
        ? data.activeFamilyId
        : null,
    updatedAt: data.updatedAt
  };
}

export async function setUserActiveFamilyId(userId: string, familyId: string | null) {
  const db = requireDb();

  await setDoc(
    doc(db, 'users', userId),
    {
      activeFamilyId: familyId,
      updatedAt: serverTimestamp()
    },
    { merge: true }
  );
}
