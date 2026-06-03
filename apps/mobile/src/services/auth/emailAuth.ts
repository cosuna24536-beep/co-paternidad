import {
  createUserWithEmailAndPassword,
  onAuthStateChanged,
  sendPasswordResetEmail,
  signInWithEmailAndPassword,
  signOut,
  updateProfile,
  type User
} from 'firebase/auth';

import { FirebaseNotConfiguredError } from '../firebase/errors';
import { getFirebaseServices } from '../firebase/client';

export type AuthCredentials = {
  email: string;
  password: string;
};

export type RegisterInput = AuthCredentials & {
  displayName: string;
};

export function requireFirebaseAuth() {
  const services = getFirebaseServices();

  if (!services) {
    throw new FirebaseNotConfiguredError();
  }

  return services.auth;
}

export async function registerWithEmail(input: RegisterInput) {
  const auth = requireFirebaseAuth();
  const result = await createUserWithEmailAndPassword(
    auth,
    input.email.trim(),
    input.password
  );

  if (input.displayName.trim()) {
    await updateProfile(result.user, {
      displayName: input.displayName.trim()
    });
  }

  return result.user;
}

export async function signInWithEmail(input: AuthCredentials) {
  const auth = requireFirebaseAuth();
  const result = await signInWithEmailAndPassword(
    auth,
    input.email.trim(),
    input.password
  );

  return result.user;
}

export async function sendPasswordReset(input: Pick<AuthCredentials, 'email'>) {
  const auth = requireFirebaseAuth();
  await sendPasswordResetEmail(auth, input.email.trim());
}

export async function signOutCurrentUser() {
  const auth = requireFirebaseAuth();
  await signOut(auth);
}

export function subscribeToAuthState(callback: (user: User | null) => void) {
  const auth = requireFirebaseAuth();
  return onAuthStateChanged(auth, callback);
}
