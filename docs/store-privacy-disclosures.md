# CoParenting MX - Store Privacy Disclosures

Use this file as the working checklist for Apple App Privacy and Google Play
Data Safety. Keep it aligned with the actual production build, public privacy
policy, Firebase configuration, RevenueCat configuration and any future
analytics, crash reporting, notifications or AI providers.

Last local review: 2026-06-05.

## Scope For V1 Submission

- Commercial model proposal: Gratis, Familiar Esencial and Familiar Plus IA;
  confirm which plans and ad SDK are actually present in each submitted build.
- Children are profiles/data only, not app users.
- The current build has no ads or third-party advertising SDK. Discreet ads are
  planned for the permanent free tier; update this disclosure, the public
  privacy policy and Google Play Data Safety before integrating an ad SDK.
- No analytics SDK declared in the current production build.
- No crash reporting SDK declared in the current production build.
- No push notifications declared in the current production build.
- No AI provider declared in the current production build.
- No camera, microphone, location, contacts or calendar permissions declared in
  the current production build.
- Payments are handled by Apple App Store / Google Play / RevenueCat.
- CoParenting MX does not collect card numbers.

## Apple App Privacy Draft

Apple wording changes over time. Use this as a draft, then confirm each answer
inside App Store Connect against the final build.

### Data Linked To The User

| Apple category | Data types | Purpose |
| --- | --- | --- |
| Contact Info | Email address, name | App functionality, account management, support and privacy requests. |
| User Content | Documents, photos, family notes, events, agreements, receipts | App functionality for family coordination. |
| Identifiers | User ID, family ID | Authentication, authorization, entitlement lookup and audit trail. |
| Purchases | Subscription status, product ID, store, renewal state | App functionality, entitlement validation and fraud prevention. |
| Financial Info | App-entered shared expenses only | App functionality for expense tracking. |

### Data Not Collected In V1 Unless Added Later

- Location.
- Contacts.
- Browsing history.
- Search history.
- Health and fitness.
- Sensitive info as a separate Apple category, unless legal review determines
  uploaded documents or notes must be classified there.
- Usage data from analytics.
- Diagnostics from crash reporting.
- Advertising data.

### Tracking

Draft answer: No tracking for advertising or cross-app profiling.

Do not enable tracking, advertising SDKs or cross-app analytics without updating
this file, the public privacy policy and App Store Connect.

Local guard: `npm run mobile:check:privacy-disclosures` fails if the mobile app
adds common analytics, crash reporting, push notification, advertising,
location, contacts or AI provider SDKs while this v1 disclosure still says they
are not present.

Native permission guard: `npm run mobile:introspect:check` fails if the
generated Android/iOS config introduces unreviewed sensitive permissions. The v1
Android allowlist is internet, vibration, legacy storage capped to Android 12L
or lower, and the Expo-managed `SYSTEM_ALERT_WINDOW` removal marker.

## Google Play Data Safety Draft

Google wording changes over time. Use this as a draft, then confirm each answer
inside Play Console against the final build.

| Google category | Collected | Shared | Required | Purpose |
| --- | --- | --- | --- | --- |
| Personal info: Name | Yes | No | Yes | Account management and family display. |
| Personal info: Email address | Yes | No | Yes | Authentication, support and privacy requests. |
| User IDs | Yes | No | Yes | Authentication, authorization and audit trail. |
| Photos and videos | Yes, if uploaded | No | Optional user action | Receipts, diary photos and family documents. |
| Files and docs | Yes, if uploaded | No | Optional user action | Receipts and family document storage. |
| Financial info: Purchase history | Yes | No | Yes for subscribers | Subscription state and entitlement validation. |
| Financial info: Other financial info | Yes | No | Optional user action | App-entered shared expense tracking. |
| App activity: In-app interactions | Yes | No | Yes | Audit trail for family actions, agreements and access changes. |

### Google Data Deletion

- In-app deletion path: `Privacidad y soporte` > `Eliminar cuenta`.
- Web deletion resource: `https://coparentingmx.com/legal/delete-account.html`.
- The app explains that account deletion does not cancel Apple/Google
  subscriptions automatically.
- Shared family records, audit entries, billing records and documents may
  require review or retention when they affect other authorized adults, legal
  obligations, security or fraud prevention.

## Provider Mapping

| Provider | Data role in v1 | Store disclosure impact |
| --- | --- | --- |
| Firebase Auth | Adult account auth and user IDs. | Contact info and identifiers. |
| Firestore | Family records, membership, subscription state, audit trail. | User content, identifiers, app activity, financial info. |
| Firebase Storage | Receipts, documents and family photos uploaded by adults. | Photos/videos and files/docs if uploaded. |
| Firebase Functions | Backend validation and sensitive writes. | Same categories as the data processed. |
| RevenueCat | Subscription state, purchase entitlement events and family/purchaser identifiers used to link family purchases. | Purchase history/subscription state and pseudonymous identifiers. |
| Apple App Store / Google Play | Native in-app purchases. | Purchase history/subscription state. |
| Alibaba Cloud Model Studio (Singapore) | User-entered chat text is sent only when the AI feature is enabled. Family, member and child names are not added by the backend; users could still type identifiers into the text themselves. Alibaba states prompts and responses may be retained for up to 30 days by default. | Treat this as external processing and review Google Play Data Safety classification against the account and service terms. Disclose the provider, data, and retention in store declarations and the privacy policy before enabling AI in a release. |

## Review Triggers

Update this file, `public/legal/privacy.html`, App Store Connect and Play
Console before release if any of these are added:

- Analytics.
- Crash reporting.
- Push notifications.
- AI services.
- Location.
- Contact import.
- Child login or child participation.
- Advertising, attribution or tracking SDKs.
- External support tools that ingest user content.
