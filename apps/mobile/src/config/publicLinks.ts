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

  return value.replace(/\/+$/, '');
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
