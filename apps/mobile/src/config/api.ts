export function getApiBaseUrl() {
  const value = process.env.EXPO_PUBLIC_API_BASE_URL?.trim();

  if (!value) {
    return null;
  }

  try {
    const url = new URL(value);
    const isLocalHost =
      url.hostname === 'localhost' ||
      url.hostname === '127.0.0.1' ||
      url.hostname === '::1';

    if (url.protocol !== 'https:' && !isLocalHost) {
      return null;
    }

    return value.replace(/\/+$/, '');
  } catch {
    return null;
  }
}

export function getApiSetupState() {
  return {
    configured: Boolean(getApiBaseUrl()),
    missingKeys: getApiBaseUrl() ? [] : ['EXPO_PUBLIC_API_BASE_URL']
  };
}

