# CoParenting MX - Store Submission Evidence

Use this file as the final evidence checklist before submitting Android/iOS
builds for review. Keep account-specific IDs and screenshots out of git unless
they are safe to publish; store private evidence in the launch workspace.
Use `docs/store-review-package-template.md` to prepare Apple/Google review notes
without committing sandbox credentials.

## Release Candidate

- App version: `1.0.0`
- iOS build number: `1`
- Android version code: `1`
- iOS bundle id: `com.coparentingmx.app`
- Android package: `com.coparentingmx.app`
- Launch plans: Gratis, `Familiar Esencial` and `Familiar Plus IA`
- Technical diagnostics flag: `EXPO_PUBLIC_SHOW_TECHNICAL_STATUS=false`

## Required Commands

Run these from the repository root after the real backend, RevenueCat and EAS
values are configured:

```bash
npm run doctor
npm run store:preflight
npm run mobile:eas:build:development
npm run mobile:eas:build:production
```

Record private evidence:

- `npm run doctor` output with no `FAIL` entries.
- `npm run store:preflight` output showing all repo and external checks green.
- EAS development build URL.
- EAS production build URL.
- App Store Connect build number matches `1`.
- Google Play internal testing version code matches `1`.
- Store compliance answers reviewed against
  `docs/store-compliance-questionnaire.md`.
- Private App Store Review notes package prepared.
- Private Google Play review notes package prepared.
- Private screenshot manifest completed from
  `docs/store-screenshot-manifest-template.md`.
- Sandbox reviewer account instructions prepared.
- Support escalation owner and response window prepared.

Increment `expo.version`, `ios.buildNumber` and `android.versionCode` before
each new submitted build, then re-run `npm run mobile:check:release-version`.

Set the matching local flags in `.store-submission.env` only after the evidence
exists. The file is ignored by git and should not contain secrets.
Set `STORE_COMPLIANCE_ANSWERS_REVIEWED=true` only after the App Store Connect
and Google Play Console answers have been checked against the final production
build.

## Public URL Evidence

Each URL must load without login, geoblocking, or unpublished preview tokens:

- `https://coparentingmx-legal.web.app/legal/privacy.html`
- `https://coparentingmx.com/legal/terms.html`
- `https://coparentingmx-legal.web.app/legal/delete-account.html`
- `https://coparentingmx-legal.web.app/legal/delete-data.html`
- `https://coparentingmx.com/legal/support.html`

Record private evidence:

- Browser screenshots of all four pages.
- HTTP status checks showing `200`.
- Confirmation that pages do not include `noindex`.
- Confirmation that store metadata uses the same public URLs.

Command:

```bash
npm run store:check:legal-urls
```

This uses `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL` from `apps/mobile/.env`. Pass a URL
argument only when verifying a different deployment target.

## Backend Evidence

Record private evidence:

- Hostinger VPS API health check returns `{"ok":true,"database":true}`.
- Postgres container is healthy.
- API container is running.
- `coparenting-api.caalisolutions.com` DNS points to the VPS.
- HTTPS certificate is active through Caddy.
- Private uploads volume exists.
- Hosting deployed or alternate legal-page host deployed.
- `REVENUECAT_WEBHOOK_AUTH_HEADER` secret exists.

Do not record secret values in this file.

## RevenueCat Evidence

Record private evidence:

- RevenueCat project id/name.
- iOS app connected.
- Android app connected.
- iOS SDK API key set in EAS.
- Android SDK API key set in EAS.
- Webhook URL points to `https://coparenting-api.caalisolutions.com/webhooks/revenuecat`.
- Webhook authorization header matches `REVENUECAT_WEBHOOK_AUTH_HEADER`.
- Postgres `subscriptions` row is updated for the family.
- Entitlement `essential_access` exists.
- Entitlement `ai_access` exists.
- Product `essential_monthly` exists and grants `essential_access`.
- Product `plus_ia_monthly` (`Familiar Plus IA`) exists and grants
  `essential_access` plus `ai_access`.
- Current v1 offering includes `essential_monthly`.
- Current offering includes `essential_monthly`, `plus_ia_monthly` and
  `plus_ia_yearly`, each mapped to the intended entitlement and package.

## Apple Evidence

Record private evidence:

- Apple Developer account active.
- App Store Connect app created.
- Bundle id `com.coparentingmx.app` registered.
- Auto-renewable subscription group created.
- Product `essential_monthly` created with 14-day trial and `$69 MXN/mes`.
- Products `plus_ia_monthly` and `plus_ia_yearly` created at `$139 MXN/mes`
  and `$999 MXN/año`, each with 10-day trial.
- TestFlight build processed.
- App Privacy answers match `docs/store-privacy-disclosures.md`.
- Age rating, export compliance, content rights and tracking answers match
  `docs/store-compliance-questionnaire.md`.
- Account deletion URL entered.
- Privacy Policy URL entered.
- Support URL entered.
- Review notes include sandbox account and family subscription context.
- Review notes explain that children are profiles/data only and cannot sign in.
- Review notes explain that account deletion does not cancel Apple
  subscriptions automatically.
- Escalation contact is ready for reviewer questions.

## Google Evidence

Record private evidence:

- Google Play app created.
- Package `com.coparentingmx.app` registered.
- Internal testing track created.
- Subscription/base plan `essential_monthly` created with 14-day trial and
  `$69 MXN/mes`.
- Plus monthly and annual base plans created at `$139 MXN/mes` and `$999 MXN/año`,
  each with a 10-day trial.
- Data Safety answers match `docs/store-privacy-disclosures.md`.
- Target audience, content, ads/tracking and payments answers match
  `docs/store-compliance-questionnaire.md`.
- Account deletion URL entered.
- Privacy Policy URL entered.
- Support URL entered.
- Internal testing build installable on a real Android device.
- Review notes include sandbox account and family subscription context.
- Review notes explain that children are profiles/data only and cannot sign in.
- Review notes explain that account deletion does not cancel Google Play
  subscriptions automatically.
- Escalation contact is ready for reviewer questions.

## Sandbox Flow Evidence

Run with real sandbox products and capture private evidence for each item:

- New adult signs up with email/password.
- Adult creates family and child profile.
- Adult starts trial or purchase for `essential_monthly`.
- RevenueCat webhook receives purchase event.
- Firestore writes `families/{familyId}/subscriptions/current`.
- Subscription has `planId=essential_monthly`.
- Subscription has `status=active` or `trialing`.
- Subscription has `entitlements=["essential_access"]`.
- Subscription has expected `payerUserId`.
- Co-parent joins through invite without buying a second subscription.
- Manager creates event, expense, agreement request and family file.
- Viewer cannot perform manager-only writes.
- Account deletion request can be started from inside the app.
- Store subscription management opens from inside the app.
- Restore purchases recovers the family entitlement.
- Cancelled subscription keeps access through `currentPeriodEndsAt`.
- Expired subscription stops core write access.

## Submit / Hold Decision

Submit only when:

- `npm run doctor` has no failures.
- `npm run store:preflight` passes.
- All private evidence sections above are complete.
- Private review package is prepared without committing test credentials.
- Legal/support pages are publicly reachable.
- `Familiar Esencial` sandbox purchase updates backend entitlements.
- Familiar Plus IA products, trial offers and AI quotas are configured and
  disclosed consistently.
- No external web payment is shown for unlocking mobile digital features.
