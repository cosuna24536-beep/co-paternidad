# CoParenting MX - External Data Checklist

Use this checklist before creating `.firebaserc`, `apps/mobile/.env`, Firebase
secrets, RevenueCat products, EAS builds, or store submissions. Do not commit
secret files or private credentials.

After collecting the values, apply them with
`docs/store-external-environment-setup.md`.

## Legal And Public Support

- Legal business name or responsible person: `C&A Solutions`.
- Public developer/support email: `contacto@caalisolutions.com`.
- Recommended public HTTPS base URL for legal pages:
  `https://coparentingmx.com`.
- Final privacy policy text reviewed for Apple/Google.
- Final terms text reviewed for subscriptions and family data.
- Final account/data deletion wording and operational owner.
- Legal hosting decision: Cloudflare Pages.
- Domain availability to confirm and purchase in Cloudflare:
  `coparentingmx.com`.

## Firebase

- Firebase project ID.
- Confirmation that email/password Auth is enabled.
- Firebase web app config:
  - `EXPO_PUBLIC_FIREBASE_API_KEY`
  - `EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN`
  - `EXPO_PUBLIC_FIREBASE_PROJECT_ID`
  - `EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET`
  - `EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID`
  - `EXPO_PUBLIC_FIREBASE_APP_ID`
- Firebase iOS app registered with bundle ID `com.coparentingmx.app`.
- Firebase Android app registered with package `com.coparentingmx.app`.
- Decision whether Firebase Hosting will serve `dist`.

## RevenueCat

- RevenueCat project ID/name.
- iOS public SDK key.
- Android public SDK key.
- Webhook shared secret value for `REVENUECAT_WEBHOOK_AUTH_HEADER`.
- Offering that includes `essential_monthly`.
- Entitlement `essential_access`.
- Prepared but hidden product `plus_ia_monthly`.
- Prepared but hidden entitlement `ai_access`.

## Apple

- Apple Developer Program account ready.
- App Store Connect app created.
- Bundle ID: `com.coparentingmx.app`.
- Subscription group created.
- `essential_monthly` auto-renewable subscription:
  - `$99 MXN/mes`
  - 14-day trial
  - family-level app access copy.
- `plus_ia_monthly` created only if desired for sandbox preparation.
- Sandbox tester account.

## Google Play

- Google Play Console account ready.
- App created.
- Package name: `com.coparentingmx.app`.
- `essential_monthly` subscription/base plan:
  - `$99 MXN/mes`
  - 14-day trial
  - family-level app access copy.
- `plus_ia_monthly` created only if desired for sandbox preparation.
- License tester account.
- Account deletion URL ready.
- Data Safety draft ready.

## Expo / EAS

- Expo account ready and logged in locally.
- EAS project linked if needed.
- Decision to let EAS manage iOS/Android credentials.
- EAS environment variables set for development, preview, and production.
- `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL=https://co-paternidad.web.app` in local env and
  EAS environments.
- `EXPO_PUBLIC_API_BASE_URL=https://coparenting-api.caalisolutions.com` in local env and
  EAS environments for store builds.
- `EXPO_PUBLIC_USE_FIREBASE_EMULATORS=false` for store builds.
- `EXPO_PUBLIC_ENABLE_PLUS_IA=false` for v1 store launch.
- `EXPO_PUBLIC_SHOW_TECHNICAL_STATUS=false` for store builds.
- Development build target device available for sandbox testing.

## Launch Decision

- v1 visible plan: `Familiar Esencial`.
- `EXPO_PUBLIC_ENABLE_PLUS_IA=false` for store launch.
- No free AI chat in Esencial.
- No Stripe/Openpay links inside the mobile app for digital unlocks.
- No child login or child participation in v1.
