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
- Offering with `essential_monthly`, `plus_ia_monthly` and `plus_ia_yearly`.
- Entitlement `essential_access`.
- Plus products `plus_ia_monthly` and `plus_ia_yearly` in the offering.
- Entitlements: Esencial receives `essential_access`; Plus receives
  `essential_access` and `ai_access`.

## Apple

- Apple Developer Program account ready.
- App Store Connect app created.
- Bundle ID: `com.coparentingmx.app`.
- Subscription group created.
- `essential_monthly` auto-renewable subscription:
  - `$69 MXN/mes`
  - 14-day trial
  - family-level app access copy.
- `plus_ia_monthly`: `$139 MXN/mes`, 10-day trial, 25 AI calls/month
  (maximum 10 during trial).
- `plus_ia_yearly`: `$999 MXN/año`, 10-day trial, 25 AI calls/month
  (maximum 10 during trial).
- Sandbox tester account.

## Google Play

- Google Play Console account ready.
- Google Payments merchant account activated, with required identity, tax and
  payout details entered by the account owner.
- App created.
- Package name: `com.coparentingmx.app`.
- `essential_monthly` subscription/base plan:
  - `$69 MXN/mes`
  - 14-day trial
  - family-level app access copy.
- `plus_ia_monthly`: `$139 MXN/mes`, 10-day trial, 25 AI calls/month
  (maximum 10 during trial).
- `plus_ia_yearly`: `$999 MXN/año`, 10-day trial, 25 AI calls/month
  (maximum 10 during trial).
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
- Plus products visible in the production offering after price/trial verification.
- `EXPO_PUBLIC_SHOW_TECHNICAL_STATUS=false` for store builds.
- Development build target device available for sandbox testing.

## Launch Decision

- Visible plans: Gratis, Familiar Esencial and Familiar Plus IA.
- Esencial: 10 AI calls/month; Plus: 25/month (10 during trial).
- No Stripe/Openpay links inside the mobile app for digital unlocks.
- No child login or child participation in v1.
