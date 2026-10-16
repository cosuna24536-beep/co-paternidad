# CoParenting MX - Store External Environment Setup

Use this guide after the accounts in `docs/external-data-checklist.md` exist.
It keeps real credentials out of git while making the Android/iOS sandbox setup
repeatable.

## Files That Must Stay Local

Do not commit these files:

- `.firebaserc`
- `apps/mobile/.env`
- `.store-submission.env`
- `GoogleService-Info.plist`
- `google-services.json`
- service account JSON files
- `.jks`, `.keystore`, `.mobileprovision`, or `.p8` files

The repo intentionally tracks only examples and public config.

## Firebase Local Setup

Create the local-only files from the tracked examples:

```bash
npm run store:bootstrap:local-env
```

The command is safe to rerun: it skips files that already exist and does not
overwrite local credentials or existing evidence flags. If
`.store-submission.env.example` adds new evidence flags later, rerunning the
command appends only the missing flags to `.store-submission.env` with `false`.

Then replace `.firebaserc` `projects.default` with the real Firebase project id
and fill `apps/mobile/.env` with the Firebase web app config for project
`com.coparentingmx.app`.

Required Firebase values:

- `EXPO_PUBLIC_FIREBASE_API_KEY`
- `EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN`
- `EXPO_PUBLIC_FIREBASE_PROJECT_ID`
- `EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET`
- `EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID`
- `EXPO_PUBLIC_FIREBASE_APP_ID`

Required launch flags:

- `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL=https://co-paternidad.web.app`
- `EXPO_PUBLIC_API_BASE_URL=https://coparenting-api.caalisolutions.com`
- `EXPO_PUBLIC_USE_FIREBASE_EMULATORS=false`
- `EXPO_PUBLIC_ENABLE_PLUS_IA=true` (legacy Expo builds only; Flutter uses the
  active RevenueCat offering)
- `EXPO_PUBLIC_SHOW_TECHNICAL_STATUS=false`

## RevenueCat Local Setup

Create the RevenueCat project and apps before filling these values:

- `EXPO_PUBLIC_REVENUECAT_IOS_API_KEY`
- `EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY`

RevenueCat products and entitlements must match the app constants:

| Product | Launch state | Entitlements |
| --- | --- | --- |
| `essential_monthly` | Visible for v1 | `essential_access` |
| `plus_ia_monthly` | Available | `essential_access`, `ai_access` |
| `plus_ia_yearly` | Available | `essential_access`, `ai_access` |

Configure Esencial at `$69 MXN/mes` with a 14-day trial; Plus monthly at
`$139 MXN/mes` and annual at `$999 MXN/año`, each with a 10-day trial.
Verify AI quotas: Esencial 10/month; Plus 25/month and maximum 10 during trial.

The mobile app identifies RevenueCat customers with the active `familyId`.
Purchase attributes also send:

- `coparenting_family_id`
- `coparenting_purchaser_uid`
- `coparenting_purchaser_email`, when available

## RevenueCat Webhook Secret

For the Hostinger VPS backend, `REVENUECAT_WEBHOOK_AUTH_HEADER` lives in the
VPS file `/opt/coparenting/deploy/hostinger/.env`. The value should be the full
header value RevenueCat will send, for example `Bearer <random-value>`.

```bash
ssh root@177.7.41.181 "grep '^REVENUECAT_WEBHOOK_AUTH_HEADER=' /opt/coparenting/deploy/hostinger/.env"
```

Configure the RevenueCat webhook to call the Hostinger VPS API webhook with:

- URL: `https://coparenting-api.caalisolutions.com/webhooks/revenuecat`
- Method: `POST`
- Header: `Authorization: <same value stored in `REVENUECAT_WEBHOOK_AUTH_HEADER`>`

## Firebase Deploy

If using Firebase, after `.firebaserc`, Firebase Auth, Firestore, Storage and
the webhook secret exist, deploy from the repository root:

```bash
npm run store:preflight
npm run firebase:deploy:rules
npm run firebase:deploy:functions
npm run firebase:deploy:hosting
```

Or deploy all Firebase targets after the preflight is green:

```bash
npm run store:preflight
npm run firebase:deploy:all
```

Use Hosting only if `https://coparentingmx.com` or the chosen public domain is
pointed at Firebase Hosting. If Cloudflare Pages is used for legal pages,
deploy `dist/` there after `npm run build` instead.

## Store Submission Evidence Flags

`npm run store:bootstrap:local-env` creates `.store-submission.env` from
`.store-submission.env.example` when it is missing. Set each value to `true`
only after the matching private evidence is captured in the launch workspace:

- `STORE_PUBLIC_LEGAL_URLS_VERIFIED`
- `STORE_FIREBASE_DEPLOYED` after either the Firebase stack is deployed or the
  Hostinger VPS API/Postgres/uploads backend is deployed and health-checked.
- `STORE_REVENUECAT_WEBHOOK_CONFIGURED`
- `STORE_PRODUCTS_CONFIGURED`
- `STORE_EAS_DEVELOPMENT_BUILD_TESTED`
- `STORE_EAS_PRODUCTION_BUILD_CREATED`
- `STORE_COMPLIANCE_ANSWERS_REVIEWED`
- `STORE_REVIEW_PACKAGE_PREPARED`
- `STORE_SANDBOX_PURCHASE_TESTED`

These flags contain no secrets. They make `npm run doctor` fail until the final
external submission evidence exists.

Use `docs/store-review-package-template.md` to prepare the private App Store and
Google Play review notes. Keep sandbox credentials and reviewer accounts outside
git, then set `STORE_REVIEW_PACKAGE_PREPARED=true` only after those private
notes are ready in the store consoles or launch workspace.

To verify the public legal URLs before setting
`STORE_PUBLIC_LEGAL_URLS_VERIFIED=true`, run:

```bash
npm run store:check:legal-urls
```

The script reads `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL` from `apps/mobile/.env`.
Pass an explicit URL only when checking a different host:

```bash
npm run store:check:legal-urls -- https://coparentingmx.com
```

For local development while Vite is running:

```bash
npm run store:check:legal-urls -- http://127.0.0.1:5173
```

## EAS Environment Variables

Set the same public Expo variables in each EAS environment used for real builds.
Use `development` and `preview` for sandbox testing before production.

To print a complete command template for all three EAS environments:

```bash
npm run store:eas:env-template
```

To print only one environment:

```bash
npm run store:eas:env-template -- development
npm run store:eas:env-template -- preview
npm run store:eas:env-template -- production
```

For command help:

```bash
npm run store:eas:env-template -- --help
```

The template is generated from `apps/mobile/.env.example` and prints
placeholders/defaults only. Fill real Firebase and RevenueCat values outside
git.

```bash
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_FIREBASE_API_KEY --value "<firebase-api-key>"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN --value "<project>.firebaseapp.com"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_FIREBASE_PROJECT_ID --value "<project-id>"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET --value "<project>.appspot.com"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID --value "<sender-id>"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_FIREBASE_APP_ID --value "<firebase-app-id>"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_REVENUECAT_IOS_API_KEY --value "<revenuecat-ios-key>"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY --value "<revenuecat-android-key>"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_PUBLIC_WEB_BASE_URL --value "https://co-paternidad.web.app"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_API_BASE_URL --value "https://coparenting-api.caalisolutions.com"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_USE_FIREBASE_EMULATORS --value "false"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_ENABLE_PLUS_IA --value "false"
npx --yes eas-cli@20.0.0 env:create --environment development --name EXPO_PUBLIC_SHOW_TECHNICAL_STATUS --value "false"
```

Repeat the same names for `preview` and `production`, changing values only when
the target Firebase or RevenueCat project is intentionally different.

## Pre-Submission Verification

Run these after local env files and external products are configured:

```bash
npm run store:status
npm run store:preflight
```

Then create an internal build and test the real sandbox flow:

```bash
npm run mobile:eas:build:development
```

The store submission should wait until `npm run doctor` is green and a sandbox
purchase writes `families/{familyId}/subscriptions/current` through the
RevenueCat webhook.
