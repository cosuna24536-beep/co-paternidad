import AsyncStorage from '@react-native-async-storage/async-storage';

import { getApiBaseUrl } from '../../config/api';

const authTokenStorageKey = 'coparentingmx.api.authToken';
let authToken: string | null = null;

export class ApiNotConfiguredError extends Error {
  constructor() {
    super('EXPO_PUBLIC_API_BASE_URL is not configured.');
    this.name = 'ApiNotConfiguredError';
  }
}

export async function setApiAuthToken(token: string | null) {
  authToken = token;

  if (token) {
    await AsyncStorage.setItem(authTokenStorageKey, token);
  } else {
    await AsyncStorage.removeItem(authTokenStorageKey);
  }
}

export async function getApiAuthToken() {
  if (authToken) {
    return authToken;
  }

  authToken = await AsyncStorage.getItem(authTokenStorageKey);
  return authToken;
}

export async function apiRequest<T>(
  path: string,
  options: RequestInit & { authenticated?: boolean } = {}
): Promise<T> {
  const baseUrl = getApiBaseUrl();

  if (!baseUrl) {
    throw new ApiNotConfiguredError();
  }

  const headers = new Headers(options.headers);

  if (!(options.body instanceof FormData) && !headers.has('Content-Type')) {
    headers.set('Content-Type', 'application/json');
  }

  if (options.authenticated !== false) {
    const token = await getApiAuthToken();

    if (token) {
      headers.set('Authorization', `Bearer ${token}`);
    }
  }

  const response = await fetch(`${baseUrl}${path}`, {
    ...options,
    headers
  });

  if (!response.ok) {
    const message = await readErrorMessage(response);
    throw new Error(message);
  }

  if (response.status === 204) {
    return undefined as T;
  }

  return response.json() as Promise<T>;
}

export function subscribeWithPolling(
  load: () => Promise<void>,
  onError: (error: Error) => void,
  intervalMs = 5000
) {
  let active = true;

  const run = () => {
    load().catch((error) => {
      if (active) {
        onError(error instanceof Error ? error : new Error('API request failed.'));
      }
    });
  };

  run();
  const interval = setInterval(run, intervalMs);

  return () => {
    active = false;
    clearInterval(interval);
  };
}

async function readErrorMessage(response: Response) {
  try {
    const body = await response.json();

    if (typeof body?.error === 'string') {
      return body.error;
    }
  } catch {
    // Fall through to generic status text.
  }

  return response.statusText || `Request failed with status ${response.status}`;
}
