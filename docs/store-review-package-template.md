# CoParenting MX - Store Review Package Template

Use this public template to prepare the private App Store Connect and Google
Play review notes. Do not commit sandbox usernames, passwords, Apple IDs,
Google accounts, reviewer screenshots or account-specific IDs.

## Private Fields To Fill Outside Git

- Sandbox reviewer email:
- Sandbox reviewer password:
- Test family name:
- Test adult role:
- Test subscription state:
- Test data set confirms no real minors' data:
- Android package/version code under test:
- Flutter build identifier under test:
- App Store Connect build:
- Google Play internal testing release:
- Apple sandbox product tested:
- Google Play license tester configured:
- Support escalation owner:
- Support escalation response window:

## Shared Review Context

CoParenting MX is a family coordination app for authorized adults. Children are
profiles/data only in v1: they do not sign in, message, vote, receive
notifications or make purchases.

The available plans are Gratis, `Familiar Esencial` and `Familiar Plus IA`:

- Product ID: `essential_monthly`
- Price: `$69 MXN/mes`
- Trial: 14 days
- Entitlement: `essential_access`
- Scope: one family space, not one individual user.

- Plus monthly: `$139 MXN/mes`; Plus annual: `$999 MXN/año`.
- Esencial includes 10 AI calls/month. Plus includes 25/month and up to 10
  during its 10-day trial. Esencial trial: 14 days.

The app does not include external web payment links for unlocking mobile
digital features. Subscription management opens the native Apple or Google
subscription management surface.

Account deletion can be initiated inside the app from `Configuración > Cuenta`.
The public deletion page is:

`https://coparentingmx-legal.web.app/legal/delete-account.html`
Selected-data deletion: `https://coparentingmx-legal.web.app/legal/delete-data.html`

Account deletion does not cancel Apple App Store or Google Play subscriptions
automatically; users are told to manage cancellation through the store
subscription settings.

## Apple App Review Notes Draft

Please review CoParenting MX with the private sandbox reviewer account provided
in the review notes field.

Recommended path:

1. Sign in with the sandbox reviewer account.
2. Open or create the test family.
3. Review the Familiar Esencial subscription screen for `essential_monthly`.
4. Confirm the family-level subscription context: one payer unlocks the family
   space for authorized adults.
5. Open `Configuración > Cuenta` to find export, account deletion, legal links and
   subscription management.

Children are profiles/data only in this v1 build and cannot sign in or interact
as app users. The app does not provide legal, psychological, medical or family
diagnosis/advice.

Public URLs:

- Privacy Policy: `https://coparentingmx-legal.web.app/legal/privacy.html`
- Terms: `https://coparentingmx-legal.web.app/legal/terms.html`
- Account Deletion: `https://coparentingmx-legal.web.app/legal/delete-account.html`
- Support: `https://coparentingmx-legal.web.app/legal/support.html`

## Google Play Review Notes Draft

Please review CoParenting MX with the private sandbox reviewer account provided
in Play Console.

Recommended path:

1. Sign in with the sandbox reviewer account.
2. Open or create the test family.
3. Review the Familiar Esencial subscription screen for `essential_monthly`.
4. Confirm the family-level subscription context: one payer unlocks the family
   space for authorized adults.
5. Open `Configuración > Cuenta` to find export, account deletion, legal links and
   subscription management.

Children are profiles/data only in this v1 build and cannot sign in or interact
as app users. The app does not provide legal, psychological, medical or family
diagnosis/advice.

Public URLs:

- Privacy Policy: `https://coparentingmx-legal.web.app/legal/privacy.html`
- Terms: `https://coparentingmx-legal.web.app/legal/terms.html`
- Account Deletion: `https://coparentingmx-legal.web.app/legal/delete-account.html`
- Support: `https://coparentingmx-legal.web.app/legal/support.html`

## Before Setting STORE_REVIEW_PACKAGE_PREPARED=true

- Private sandbox reviewer credentials exist outside git.
- Reviewer can reach a test family without seeing real minors' data.
- Test data uses fictional adult names, child profile names, events, expenses
  and files.
- App Store Connect build and Google Play internal testing release match the
  submitted `1.0.0` / build `1` / version code `1`.
- App Store / Google Play review notes include the family-level subscription context.
- Review notes explain that children are profiles/data only.
- Review notes explain account deletion and subscription cancellation separately.
- Review notes do not describe the app as legal mediation, custody advice,
  diagnosis or automated dispute resolution.
- Support escalation owner and response window are ready.
