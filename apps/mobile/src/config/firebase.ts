import type { FirebaseOptions } from 'firebase/app';

const firebaseConfigKeys = [
  'EXPO_PUBLIC_FIREBASE_API_KEY',
  'EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN',
  'EXPO_PUBLIC_FIREBASE_PROJECT_ID',
  'EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET',
  'EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID',
  'EXPO_PUBLIC_FIREBASE_APP_ID'
] as const;

type FirebaseEnvKey = (typeof firebaseConfigKeys)[number];

export function getMissingFirebaseEnvKeys() {
  return firebaseConfigKeys.filter((key) => !process.env[key]);
}

export function isFirebaseConfigured() {
  return getMissingFirebaseEnvKeys().length === 0;
}

export function getFirebaseConfig(): FirebaseOptions | null {
  if (!isFirebaseConfigured()) {
    return null;
  }

  return {
    apiKey: process.env.EXPO_PUBLIC_FIREBASE_API_KEY,
    authDomain: process.env.EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN,
    projectId: process.env.EXPO_PUBLIC_FIREBASE_PROJECT_ID,
    storageBucket: process.env.EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET,
    messagingSenderId: process.env.EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID,
    appId: process.env.EXPO_PUBLIC_FIREBASE_APP_ID
  } as FirebaseOptions;
}

export type FirebaseSetupState = {
  configured: boolean;
  missingKeys: FirebaseEnvKey[];
};

export function getFirebaseSetupState(): FirebaseSetupState {
  const missingKeys = getMissingFirebaseEnvKeys();

  return {
    configured: missingKeys.length === 0,
    missingKeys
  };
}
