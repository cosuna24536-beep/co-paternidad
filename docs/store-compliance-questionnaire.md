# CoParenting MX - Store Compliance Questionnaire

Use this file as the working checklist for App Store Connect and Google Play
compliance questions. Confirm every answer inside the store consoles against
the final production build before submission.

## App Category And Audience

- Primary category: Productivity or Lifestyle, depending on final store
  positioning.
- Target users: adults authorized to coordinate family logistics.
- Children are profiles/data only in v1.
- Children do not create accounts, sign in, message, vote, receive
  notifications or make purchases.
- The app is not directed to children.
- Screenshots and review accounts must not include real minors' data.

## Age Rating / Content

Expected v1 content posture:

- No gambling.
- No contests.
- No alcohol, tobacco, drugs or controlled substances.
- No medical treatment claims.
- No legal advice, custody advice, diagnosis or automated dispute resolution.
- No dating, social discovery or public user-generated content feed.
- No unrestricted web browser.
- No violent, sexual, hateful or graphic content created by the app.
- User-generated family content is private to authorized family adults and is
  governed by backend family access controls.

Final store-console age rating must be confirmed by answering Apple/Google
questionnaires truthfully for the submitted build.

## Encryption / Export Compliance

- Review the Android manifest and Flutter networking configuration in the AAB
  submitted to Google Play.
- The app uses standard HTTPS/TLS for the self-hosted API, Google Play Billing,
  RevenueCat and Groq Cloud AI.
- The app does not implement custom cryptography.
- Reconfirm export compliance in App Store Connect for each submitted build.

## Tracking / Ads

- Current repository build: no ads or third-party advertising SDK.
- Ads in the free tier were a proposal and have since been canceled. The
  current plan is no ads; do not declare or market advertising as present.
- Before adding an ad SDK, update `docs/store-privacy-disclosures.md`, the public
  privacy policy and store console answers; assess consent, personalized ads and
  any tracking/attribution behavior for each release region.
- Never target ads using child profiles, messages, health records, expenses or
  other family content. Keep ads off sensitive screens and purchase flows.

## User-Generated Content And Safety

- Adults may upload receipts, documents and family photos.
- Uploaded files are private to authorized family members with usable
  `essential_access`.
- There is no public feed, public profile, open chat or public discovery.
- Family file uploads are limited by API authorization and backend metadata
  registration.
- Account deletion and data export can be initiated from inside the app.

## Content Rights

- App icon, splash, screenshots and listing copy must be owned by C&A Solutions
  or explicitly licensed for store use.
- Store screenshots must use fictional/sandbox data only.
- Do not use real receipts, legal documents, private addresses, emails or
  minors' information in store assets.
- Do not use third-party logos, court seals, government marks or legal-service
  branding unless rights are confirmed outside git.

## Paid Digital Content

- Digital subscription unlocks use Apple App Store / Google Play in-app
  purchases through RevenueCat.
- No external web payment links are shown for mobile digital unlocks.
- Subscription is family-level, not per-user.
- `essential_monthly`, `plus_ia_monthly` and `plus_ia_yearly` are the planned
  subscription products; confirm their active status and offers in Play Console.

## Before Setting Submission Flags

- Store-console compliance answers match this file.
- Compliance answers match `docs/store-privacy-disclosures.md`.
- Compliance answers match public legal pages.
- Compliance answers match the final Flutter production build.
- Any answer that changes data collection, audience, content, encryption,
  tracking or payments is reflected in docs and public legal copy before review.
