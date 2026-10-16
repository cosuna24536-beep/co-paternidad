# CoParenting MX - Store Screenshot Manifest Template

Use this template in the private launch workspace when capturing App Store and
Google Play screenshots. Do not commit the captured screenshots if they include
test accounts, emails, receipts, family files or any account-specific evidence.

## Capture Rules

- Capture from the current Flutter app installed from a Play testing track or
  from a Flutter test build. Do not use Expo Go or the legacy Expo client.
- Use sandbox/test data only.
- Use fictional adult names, child profile names, events, expenses and files.
- Do not show real minors' data, receipts, legal documents, emails or addresses.
- Do not show Firebase, RevenueCat, environment variables, entitlements or
  internal diagnostics.
- Show Plus IA only when its products and offers are available in the active
  RevenueCat offering.
- Do not use screenshots that imply legal mediation, custody advice, diagnosis
  or automated dispute resolution.

## Required Scenario Slots

| Slot | Scenario | iOS captured | Android captured | Notes |
| --- | --- | --- | --- | --- |
| 1 | Welcome screen with calendar, expenses, agreements and family scope visible. | No | No |  |
| 2 | Account registration or sign-in screen. | No | No |  |
| 3 | Family creation and active child profile. | No | No |  |
| 4 | Esencial paywall/trial screen showing price and renewal context. | No | No |  |
| 5 | Events list with at least one real family event. | No | No |  |
| 6 | Expenses list with at least one MXN expense. | No | No |  |
| 7 | Centro de Acuerdos with a pending request and response buttons. | No | No |  |
| 8 | Family files section after uploading a receipt or document. | No | No |  |
| 9 | Privacy and support section showing export/deletion request status. | No | No |  |

## Recommended Device Sets

Apple App Store:

- iPhone 6.9-inch display set.
- iPhone 6.5-inch display set if requested by App Store Connect.
- iPad screenshots only if the final App Store listing requires them for the
  selected support matrix.

Google Play:

- Phone screenshots.
- 7-inch tablet screenshots if Play Console requires tablet assets.
- 10-inch tablet screenshots if Play Console requires tablet assets.

## Before Marking The Android Production Build Ready

- Screenshots match the submitted build version.
- Screenshots match `docs/store-submission-metadata.md`.
- Screenshots match `docs/store-privacy-disclosures.md`.
- No screenshot includes real minors' data or account-specific private evidence.
- Familiar Esencial is visible as the launch plan.
- Familiar Plus IA is described with 25 monthly AI calls and up to 10 during
  its 10-day trial.
