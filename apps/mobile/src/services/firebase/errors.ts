export class FirebaseNotConfiguredError extends Error {
  constructor() {
    super('Firebase is not configured. Add EXPO_PUBLIC_FIREBASE_* values first.');
    this.name = 'FirebaseNotConfiguredError';
  }
}
