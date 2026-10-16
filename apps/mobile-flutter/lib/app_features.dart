/// Opt-in feature switches for builds prepared for testing or release.
/// The backend has an independent kill switch for defense in depth.
const bool aiFeatureEnabled = bool.fromEnvironment(
  'AI_FEATURE_ENABLED',
  defaultValue: true,
);
