# CoParenting MX - Store Privacy Disclosures

Use this file as the working checklist for Apple App Privacy and Google Play
Data Safety. Keep it aligned with the actual production build, public privacy
policy, Firebase configuration, RevenueCat configuration and any future
analytics, crash reporting, notifications or AI providers.

Last local review: 2026-10-16.

## Scope For V1 Submission

- Commercial model: Gratis, Familiar Esencial and Familiar Plus IA. Esencial
  includes up to 10 AI consultations per family/month; Plus includes 25/month
  and up to 10 during its 10-day trial. The permanent Gratis tier has no AI.
- Children are profiles/data only, not app users.
- The current build has no ads or third-party advertising SDK. Discreet ads are
  planned for the permanent free tier; update this disclosure, the public
  privacy policy and Google Play Data Safety before integrating an ad SDK.
- No analytics SDK declared in the current production build.
- No crash reporting SDK declared in the current production build.
- No push notifications declared in the current production build.
- The AI chat sends user-entered messages to Alibaba Cloud Model Studio (Qwen)
  when the backend AI feature is enabled. The provider's standard retention
  policy permits prompts and responses to be retained for up to 30 days.
- The mobile app now displays an in-app disclosure and requires consent before
  the first AI message is sent. This implementation still needs a new mobile
  build and release before it can be considered active in production.
- The Flutter client defaults the AI feature on; the backend has a separate
  runtime switch defaulting off in its example configuration. Verify the
  production backend setting before claiming the AI feature is unavailable.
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
| Health & Fitness | Health information users enter in child medical profiles | App functionality for family health records. |
| Messages | Adult family chat messages and user text sent to the AI assistant | App functionality; AI replies when the feature is enabled. |
| App Activity | In-app interactions and user-generated content such as agreements and notes | App functionality and family activity history. |

### Data Not Collected In V1 Unless Added Later

- Location.
- Contacts.
- Browsing history.
- Search history.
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
| Personal info: Other information | Yes | No | Optional user action | Family profile details, including child profile dates of birth when adults add them. |
| Photos and videos | Yes, if uploaded | No | Optional user action | Receipts, diary photos and family documents. |
| Files and docs | Yes, if uploaded | No | Optional user action | Receipts and family document storage. |
| Financial info: Purchase history | Yes | No | Yes for subscribers | Subscription state and entitlement validation. |
| Financial info: Other financial info | Yes | No | Optional user action | App-entered shared expense tracking (amounts, descriptions, settlement state). |
| Health and fitness: Health info | Yes | No | Optional user action | Medical records, allergies and vaccines adults add to a child profile. |
| Messages: Other messages from the app | Yes | No | Optional user action | Family messages and AI chat text submitted by the user. |
| Calendar: Calendar events | Yes | No | Optional user action | Family calendar coordination. |
| App activity: In-app interactions | Yes | No | Required for core use | Actions and interactions needed for family features and audit history. |
| App activity: Other user-generated content | Yes | No | Optional user action | Agreements, requests and other user-entered family content. |

Transfers to contracted service providers that process data for CoParenting MX
are not reported as "shared" in Google Play Data Safety where the service
provider exception applies. AI prompts are sent only after the user chooses to
use the assistant and accepts the in-app disclosure. The public privacy notice
still identifies those providers and the data each processes.

### Google Play Deletion URLs

- Account and associated data: `https://coparentingmx-legal.web.app/legal/delete-account.html`.
- Selected records without account deletion: `https://coparentingmx-legal.web.app/legal/delete-data.html`.
- In-app record deletion is currently available for medical entries, school
  announcements, legal documents and removal of a family member, subject to
  role and shared-family effects.
| App activity: In-app interactions | Yes | No | Yes | Audit trail for family actions, agreements and access changes. |

### Google Data Deletion

- In-app deletion path: `Configuración` > `Cuenta` > `Eliminar cuenta`.
- Web deletion resource: `https://coparentingmx-legal.web.app/legal/delete-account.html`.
- Selected-record deletion: `https://coparentingmx-legal.web.app/legal/delete-data.html`.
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
| Alibaba Cloud Model Studio (Qwen) | User-entered AI chat text and generated responses. The backend does not automatically add family/member/child names, but users may enter identifying or health details. The standard policy permits retention of prompts and responses for up to 30 days. | Disclose the provider, data, purposes and retention in the public privacy notice; show the prominent in-app disclosure and collect consent before first transmission. Classify AI input under Messages / Other messages from the app. |

## Review Triggers

Update this file, `public/legal/privacy.html`, the public deletion pages, App
Store Connect and Play Console before release if any of these change:

- Analytics.
- Crash reporting.
- Push notifications.
- AI provider, model, prompts processed or retention settings.
- Location.
- Contact import.
- Child login or child participation.
- Advertising, attribution or tracking SDKs.
- External support tools that ingest user content.
