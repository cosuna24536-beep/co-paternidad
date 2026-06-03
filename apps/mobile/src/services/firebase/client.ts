import { getApp, getApps, initializeApp, type FirebaseApp } from 'firebase/app';
import { connectAuthEmulator, getAuth, type Auth } from 'firebase/auth';
import { connectFirestoreEmulator, getFirestore, type Firestore } from 'firebase/firestore';
import { connectFunctionsEmulator, getFunctions, type Functions } from 'firebase/functions';
import { connectStorageEmulator, getStorage, type FirebaseStorage } from 'firebase/storage';

import { getFirebaseConfig } from '../../config/firebase';

export type FirebaseServices = {
  app: FirebaseApp;
  auth: Auth;
  db: Firestore;
  functions: Functions;
  storage: FirebaseStorage;
};

let emulatorConnectionsApplied = false;

export function getFirebaseServices(): FirebaseServices | null {
  const config = getFirebaseConfig();

  if (!config) {
    return null;
  }

  const app = getApps().length > 0 ? getApp() : initializeApp(config);

  const auth = getAuth(app);
  const db = getFirestore(app);
  const functions = getFunctions(app);
  const storage = getStorage(app);

  maybeConnectEmulators(auth, db, functions, storage);

  return {
    app,
    auth,
    db,
    functions,
    storage
  };
}

function maybeConnectEmulators(
  auth: Auth,
  db: Firestore,
  functions: Functions,
  storage: FirebaseStorage
) {
  if (
    emulatorConnectionsApplied ||
    process.env.EXPO_PUBLIC_USE_FIREBASE_EMULATORS !== 'true'
  ) {
    return;
  }

  connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
  connectFirestoreEmulator(db, '127.0.0.1', 8080);
  connectFunctionsEmulator(functions, '127.0.0.1', 5001);
  connectStorageEmulator(storage, '127.0.0.1', 9199);
  emulatorConnectionsApplied = true;
}
