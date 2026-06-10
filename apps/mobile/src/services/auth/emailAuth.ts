import { apiRequest, getApiAuthToken, setApiAuthToken } from '../api/client';

export type AuthCredentials = {
  email: string;
  password: string;
};

export type RegisterInput = AuthCredentials & {
  displayName: string;
};

export type AppUser = {
  displayName: string | null;
  email: string | null;
  uid: string;
};

type AuthResponse = {
  token: string;
  user: {
    displayName: string;
    email: string;
    id: string;
  };
};

let currentUser: AppUser | null = null;
const listeners = new Set<(user: AppUser | null) => void>();

export async function registerWithEmail(input: RegisterInput) {
  const result = await apiRequest<AuthResponse>('/auth/register', {
    authenticated: false,
    body: JSON.stringify({
      displayName: input.displayName.trim(),
      email: input.email.trim(),
      password: input.password
    }),
    method: 'POST'
  });

  await applyAuthResult(result);
  return currentUser!;
}

export async function signInWithEmail(input: AuthCredentials) {
  const result = await apiRequest<AuthResponse>('/auth/login', {
    authenticated: false,
    body: JSON.stringify({
      email: input.email.trim(),
      password: input.password
    }),
    method: 'POST'
  });

  await applyAuthResult(result);
  return currentUser!;
}

export async function sendPasswordReset(input: Pick<AuthCredentials, 'email'>) {
  await apiRequest('/auth/password-reset', {
    authenticated: false,
    body: JSON.stringify({
      email: input.email.trim()
    }),
    method: 'POST'
  });
}

export async function reauthenticateEmailUser(_user: AppUser, password: string) {
  if (!currentUser?.email) {
    throw new Error('Esta cuenta no tiene email disponible para reautenticacion.');
  }

  await signInWithEmail({
    email: currentUser.email,
    password
  });
}

export async function signOutCurrentUser() {
  await setApiAuthToken(null);
  setCurrentUser(null);
}

export function subscribeToAuthState(callback: (user: AppUser | null) => void) {
  listeners.add(callback);
  callback(currentUser);

  void hydrateCurrentUser();

  return () => {
    listeners.delete(callback);
  };
}

async function hydrateCurrentUser() {
  const token = await getApiAuthToken();

  if (!token || currentUser) {
    return;
  }

  try {
    const result = await apiRequest<{
      user: {
        displayName: string;
        email: string;
        id: string;
      };
    }>('/me');

    setCurrentUser(mapUser(result.user));
  } catch {
    await setApiAuthToken(null);
    setCurrentUser(null);
  }
}

async function applyAuthResult(result: AuthResponse) {
  await setApiAuthToken(result.token);
  setCurrentUser(mapUser(result.user));
}

function setCurrentUser(user: AppUser | null) {
  currentUser = user;

  for (const listener of listeners) {
    listener(user);
  }
}

function mapUser(user: AuthResponse['user']): AppUser {
  return {
    displayName: user.displayName,
    email: user.email,
    uid: user.id
  };
}
