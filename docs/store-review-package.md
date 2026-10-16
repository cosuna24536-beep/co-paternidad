# CoParenting MX - Store Review Package

Prepared for Google Play Console internal testing and production submission.
Do not commit sandbox reviewer credentials — fill private fields in a local
copy or directly inside Play Console review notes.

## Build Identity

- App name: CoParenting MX
- Package: `com.coparentingmx.app`
- Flutter version: `1.0.9+31` (local AAB candidate; verify the version in the
  active Play track before using these notes).
- AAB: `apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab`.
  Do not assume this local file is the version currently in Play.
- Public trade name: C&A Solutions — `contacto@caalisolutions.com`

## Private Fields (fill outside git, directly in Play Console)

- License tester email: _________________
- License tester password: _________________
- Test family name: (use fictional, e.g. "Familia Prueba")
- Test adult role used during review: payer or coParent
- Subscription state during review: 14-day trial active via Google Play license tester
- Confirms no real minors data: yes — review account uses fictional child profile names only

## App Context For Reviewers

CoParenting MX is a family coordination app for authorized adults. It organizes
shared calendars, expenses, documents, agreements, and child profiles in a
private family space.

Children are data profiles only in v1: they do not create accounts, sign in,
send messages, receive notifications, or make purchases. All interactions are
performed by authorized adults.

The app does not provide legal, psychological, medical, or family counseling.
The Agreement Center organizes structured requests between adults; users are
responsible for reviewing and confirming their own decisions.

## Subscription

- Visible plan: `Familiar Esencial`
- Product ID: `essential_monthly`
- Price: $69 MXN/mes
- Free trial: 14 days
- Entitlement: `essential_access`
- Scope: one family space — one payer unlocks the space for all authorized family adults
- `Familiar Plus IA`: `$139 MXN/mes` or `$999 MXN/año`; 10-day trial,
  25 AI calls/month and up to 10 during the trial.

Subscription management opens the native Google Play subscription management
screen. The app does not include external web payment links for unlocking mobile
digital features.

## Account Deletion

Users can request account deletion from inside the app:

> Settings → Cuenta → Eliminar cuenta

The flow requires password re-authentication before submitting. Account deletion
does not automatically cancel Google Play subscriptions; users are informed and
directed to manage cancellation through Google Play settings.

Public deletion page: `https://coparentingmx-legal.web.app/legal/delete-account.html`
Selected-data deletion page: `https://coparentingmx-legal.web.app/legal/delete-data.html`

## Review Path (Google Play)

1. Install the build from the internal testing track.
2. Register with the license tester account.
3. Create a test family (use fictional name and fictional child profile names).
4. Explore calendar, expenses, agreements, and documents.
5. Tap the subscription banner — review `Familiar Esencial` at $69 MXN with 14-day trial.
6. Confirm the subscription is family-scoped (not per-user).
7. Navigate to `Configuración > Cuenta`:
   - Verify data export and account deletion flows are reachable.
   - Verify `Gestionar suscripcion` opens Google Play subscription management.
   - Verify privacy policy and terms links open public HTTPS pages.

## Public URLs

- Privacy Policy: `https://coparentingmx-legal.web.app/legal/privacy.html`
- Terms: `https://coparentingmx-legal.web.app/legal/terms.html`
- Account Deletion: `https://coparentingmx-legal.web.app/legal/delete-account.html`
- Support: `https://coparentingmx-legal.web.app/legal/support.html`
- Support email: `contacto@caalisolutions.com`

## Data Safety Summary (Google Play)

| Category | Collected | Shared | Purpose |
|---|---|---|---|
| Account email | Yes | No | Authentication |
| Name (display) | Yes | No | Family profile |
| Family content (events, expenses, files) | Yes | No | Core app function |
| Purchase history / subscription status | Yes (via RevenueCat and Google Play) | No* | App functionality and statistics for purchase/subscription events |
| Device identifiers | No | No | — |
| Location | No | No | — |
| Contacts | No | No | — |

*Confirm active RevenueCat integrations before retaining “No” for shared data;
RevenueCat processes purchase history and its Google Play guide recommends the
purposes App functionality and Analytics.

Data is encrypted in transit (HTTPS/TLS). Users can export and request deletion
of personal data from inside the app. No data is sold or used for ads/tracking.

## Content Rating

- No violence, sexual content, gambling, alcohol, drugs, or controlled substances.
- No dating, social discovery, or public user-generated content feed.
- No unrestricted web browser.
- User-generated content is private to authorized family members only.
- Expected rating: Everyone / PEGI 3 equivalent.

## Support Escalation

- Primary contact: `contacto@caalisolutions.com`
- Response window: 2 business days
- Responsible entity: C&A Solutions

## Checklist Before Submitting to Production Track

- [ ] License tester email added in Play Console monetization settings
- [ ] `essential_monthly` subscription created and published to internal testing track
- [ ] Confirm the intended AAB/version in the internal testing track
- [ ] Data Safety form filled in Play Console matching table above
- [ ] Content rating questionnaire completed in Play Console
- [ ] Review notes added in Play Console with sandbox account credentials
- [ ] Public legal URLs return 200 (verify with `npm run store:check:legal-urls`)
- [ ] Sandbox purchase tested end-to-end (RevenueCat webhook → self-hosted PostgreSQL)
