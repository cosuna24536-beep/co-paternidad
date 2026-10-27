# CoParenting MX - Store Privacy Disclosures

Use this file as the working checklist for Apple App Privacy and Google Play
Data Safety. Keep it aligned with the actual Flutter build, public privacy
policy, self-hosted API configuration, RevenueCat configuration and any future
analytics, crash reporting, notifications or AI providers.

Last local review: 2026-10-26.

## Current Verification Note (2026-10-26)

- Play Console production currently reports version `1.0.24 (46)` at 100% rollout. This is the live Play status, not a claim that a local AAB was rebuilt during this review.
- The public privacy notice now names the current backend provider, Groq Cloud AI. The AI request can include user-entered text and conversation context; users may include personal or sensitive information in that text.
- Groq's documentation says Inference APIs ZDR prevents retaining inputs and outputs for reliability or abuse monitoring, while usage metadata is still collected and does not contain customer inputs/outputs. Inference APIs ZDR was enabled in Personal / Default Project on 2026-10-26, and the production API was deployed with a key from that project. Global ZDR remains disabled; Batch and Fine-tuning storage remain enabled. Do not describe retention as zero for all Groq services or features.
- A Groq credential had been embedded in tracked development files. The working copies use `GROQ_API_KEY` from the environment, and the replacement key is now configured in the production API. The selected Groq project lists the replacement key; never commit credentials or print them in diagnostics. A pre-deployment API/configuration copy and PostgreSQL dump are stored on the server under `/home/cesar/coparenting/backups/pre-groq-switch-20261026/`.
- The public privacy notice was deployed and verified at `https://coparentingmx-legal.web.app/legal/privacy.html`; it now identifies Groq and Firebase Crashlytics, and describes the documented retention terms for each provider.
- Firebase Crashlytics is integrated and initialized in `apps/mobile-flutter/lib/main.dart`; it automatically reports fatal and non-fatal errors. The saved Play Console Data Safety draft now includes Crash logs and Device or other IDs, each marked collected, required, non-ephemeral, and for analytics/diagnostics. The changes have not been submitted because Play groups them with a production launch action.
- Advertising remains planned only: no advertising SDK is present and the permanent free tier currently has no ads. Update this document, the public notice and Play Data Safety before introducing ad SDKs.

## Scope For V1 Submission

- Commercial model: Gratis, Familiar Esencial and Familiar Plus IA. Esencial
  includes up to 10 AI consultations per family/month; Plus includes 25/month
  and up to 10 during its 10-day trial. The permanent Gratis tier has no AI.
- Children are profiles/data only, not app users.
- The current build has no ads or third-party advertising SDK. Discreet ads are
  planned for the permanent free tier; update this disclosure, the public
  privacy policy and Google Play Data Safety before integrating an ad SDK.
- No analytics SDK declared in the current production build.
- Firebase Crashlytics is integrated for crash and error reporting; disclose crash traces and associated installation identifiers. Firebase's published retention is 90 days before deletion begins.
- The app schedules local notifications on the device (for example, expense,
  event, medical and diary reminders). The current app has no push messaging
  service or Firebase Messaging integration; local reminders do not by
  themselves transmit their contents to a push provider.
- The AI chat sends user-entered messages and relevant conversation context to
  Groq Cloud AI (Groq, Inc.) when the backend AI feature is enabled. Groq says
  API data is not used to train models. Inference APIs ZDR is enabled for the
  production project, preventing Groq from retaining inference inputs and
  outputs for reliability or abuse monitoring. Usage metadata remains
  collected and does not contain customer inputs or outputs. If the key or
  project changes, verify the ZDR setting again; standard inference settings
  may retain prompts and outputs for up to 30 days for those purposes.
- A prior local note said the mobile app displays an in-app disclosure and
  requires consent before the first AI message. Do not rely on its old AAB
  version references below: Play Console now reports production `1.0.24 (46)`.
  Reinspect the current release source/AAB before making claims about consent
  behavior in the distributed build.
- The Flutter client defaults the AI feature on; the backend has a separate
  runtime switch defaulting off in its example configuration. The local ignored
  deployment file `deploy/selfhost/.env.api` currently sets it to `true`. This
  is not proof of the live server value; verify the active runtime before
  claiming AI is unavailable or distributing an older client without consent.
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
generated Android/iOS config introduces unreviewed sensitive permissions.
Verify the merged manifest of the actual Flutter release before declaring
permissions in Play Console.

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
| Financial info: Purchase history | Yes | No* | Yes for subscribers | App functionality (purchase validation and entitlement access) and statistics in RevenueCat. |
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
| CoParenting MX API and PostgreSQL on the self-hosted server | Account details, family records, messages, expenses, health entries, events, document metadata, audit trail and AI quota. | Collected off device for app functionality. Disclose the relevant personal, financial, messages, health, calendar, files and app activity categories. |
| Self-hosted file storage | Files and photos adults upload to family records; configured through `UPLOAD_ROOT`. | Collected off device when a user uploads photos/videos or files/docs. Confirm production storage path, backups and retention policy. |
| Google Sign-In / Google Identity | Authentication token and basic account identity authorized by the user; backend stores email, display name and Google subject ID. | Disclose name, email and user IDs. |
| RevenueCat | Subscription state, purchase history, product/entitlement events and the app-supplied family/purchaser IDs used to link family purchases. | RevenueCat's Google Play Data Safety guide requires Purchase history; mark collected and select App functionality and Analytics purposes (shown as Estadísticas in the Spanish Play form). Do not mark Shared if it processes only for the developer as a service provider and no non-provider integration receives the data. |
| Google Play Billing | Native in-app purchases; payment credentials remain with Google Play. | Disclose purchase history/subscription state. |
| Groq Cloud AI (Groq, Inc.) | User-entered AI chat text and generated responses. The backend does not automatically add family/member/child names, but users may enter identifying or health details. Inference is executed via OpenAI-compatible API without training on customer prompts. | Disclose provider, data, purposes and safety in the public privacy notice; show prominent in-app disclosure and collect consent before first transmission. Classify AI input under Messages / Other messages from the app. |
| Firebase Hosting | Serves public legal/support pages only; the Flutter app's family-data API does not use Firebase Auth, Firestore, Storage or Functions. | Do not attribute mobile family-data processing to Firebase. |

The Play Console declaration currently says collected categories are not shared.
The RevenueCat SDK is configured with an app user ID and app-defined family IDs;
this code does not set advertising identifiers or configure analytics
integrations. RevenueCat's Android Data Safety guide says purchase history is
collected and recommends the App functionality and Analytics purposes. Keep
"not shared" only while RevenueCat processes purchase data on the developer's
behalf and no configured non-service-provider integration receives it. Google
also excludes qualifying service-provider processing and certain
user-initiated/consented transfers from "sharing"; check the actual contract
and integrations for each provider and every distributed version. RevenueCat's
project dashboard was checked on 2026-10-16: 0 active integrations; the Webhooks
page listed no configured webhooks and offered only the create action. RevenueCat's
published DPA identifies RevenueCat as processor and limits processing to
documented customer instructions. This supports the service-provider exception
for the RevenueCat purchase flow, provided that DPA applies to the account's
agreement and no destinations are enabled later. The app
exposes family records to invited adults as a collaboration feature; keep the
user action/expectation basis documented.

RevenueCat source: <https://www.revenuecat.com/docs/platform-resources/google-platform-resources/google-plays-data-safety>.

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
