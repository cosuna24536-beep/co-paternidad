export class FirebaseNotConfiguredError extends Error {
  constructor() {
    super('El servicio aun no esta disponible.');
    this.name = 'FirebaseNotConfiguredError';
  }
}
