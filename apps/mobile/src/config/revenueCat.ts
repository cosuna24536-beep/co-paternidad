import { Platform } from 'react-native';

const revenueCatEnvKeys = [
  'EXPO_PUBLIC_REVENUECAT_IOS_API_KEY',
  'EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY'
] as const;

export type RevenueCatPlatform = 'ios' | 'android';

export function getRevenueCatApiKey(platform = Platform.OS) {
  if (platform === 'ios') {
    return process.env.EXPO_PUBLIC_REVENUECAT_IOS_API_KEY ?? null;
  }

  if (platform === 'android') {
    return process.env.EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY ?? null;
  }

  return null;
}

export function getMissingRevenueCatEnvKeys() {
  return revenueCatEnvKeys.filter((key) => !process.env[key]);
}

export function getRevenueCatSetupState(platform = Platform.OS) {
  return {
    configuredForCurrentPlatform: Boolean(getRevenueCatApiKey(platform)),
    platform,
    missingKeys: getMissingRevenueCatEnvKeys()
  };
}
