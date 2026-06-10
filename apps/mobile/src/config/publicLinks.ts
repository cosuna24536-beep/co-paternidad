const legalPathByKey = {
  deleteAccount: '/legal/delete-account.html',
  privacy: '/legal/privacy.html',
  support: '/legal/support.html',
  terms: '/legal/terms.html'
} as const;

export type PublicLegalLinkKey = keyof typeof legalPathByKey;

export function getPublicWebBaseUrl() {
  const value = process.env.EXPO_PUBLIC_PUBLIC_WEB_BASE_URL?.trim();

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

export function getPublicLegalUrl(key: PublicLegalLinkKey) {
  const baseUrl = getPublicWebBaseUrl();

  if (!baseUrl) {
    return null;
  }

  return `${baseUrl}${legalPathByKey[key]}`;
}

export function getPublicLegalSetupState() {
  return {
    configured: Boolean(getPublicWebBaseUrl()),
    missingKeys: getPublicWebBaseUrl() ? [] : ['EXPO_PUBLIC_PUBLIC_WEB_BASE_URL']
  };
}
