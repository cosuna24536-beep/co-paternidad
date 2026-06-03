# CoParenting MX - Infrastructure Options

This document records the recommended v1 infrastructure path given the accounts
already available: Openpay, Stripe, Cloudflare, Vercel, Supabase, and a
Hostinger VPS KVM 2.

## Recommendation

Keep Firebase as the v1 mobile backend because the current app already uses and
tests Firebase Auth, Firestore, Storage, Functions, Firestore Rules, Storage
Rules, and local emulators.

Use existing accounts this way:

| Service | v1 Role | Notes |
| --- | --- | --- |
| Firebase | Primary mobile backend | Auth, data, files, Functions, rules, RevenueCat webhook. |
| RevenueCat | Store subscription normalization | Apple/Google subscriptions only for mobile digital access. |
| Cloudflare Pages | Preferred legal/support hosting if the domain is in Cloudflare | Static public legal pages. |
| Vercel | Alternate legal/support hosting | Good if previews from Git are preferred. |
| Hostinger VPS | Optional support/backoffice/admin host | Do not make it the v1 mobile backend unless we accept ops burden. |
| Supabase | Future Firebase alternative | Strong option if we later want SQL/Postgres and RLS. |
| Stripe/Openpay | Non-mobile-digital payments only | Do not unlock iOS/Android digital features through external web payments. |

## Why Not Migrate To Supabase Now

Supabase can replace Firebase, but doing so now would require rewriting:

- Mobile auth service.
- Firestore data access and listeners.
- Firestore/Storage Rules into Postgres RLS and storage policies.
- Firebase Functions into Edge Functions or another backend.
- RevenueCat webhook handler.
- Local security tests.

That is a larger migration than the remaining store-readiness work.

## Why Not Use The Hostinger VPS As The v1 Backend

The VPS is useful, but as a primary backend it would require operating:

- API runtime and deploy pipeline.
- Database, backups, migrations, and restores.
- Auth/session security.
- Object/file storage and access control.
- Rate limiting, firewall, logs, monitoring, and OS patching.
- Webhook security and retries.

For a family app with minors' data, Firebase keeps more of this risk inside
managed services and rules that are already tested locally.

## Payment Boundary

For the iOS/Android app, mobile digital subscription unlocks must remain on
Apple/Google in-app subscriptions, normalized through RevenueCat and enforced by
the backend.

Stripe or Openpay may be useful later for:

- Web-only business plans.
- Invoicing or administrative payments.
- Offline/human services that do not unlock mobile digital app functionality.
- B2B contracts handled outside the mobile app.

They should not be linked from the mobile app to bypass store billing for
`essential_access`.

## v1 Architecture

```text
Expo mobile app
  -> RevenueCat SDK
     -> Apple / Google subscriptions
     -> RevenueCat webhook
  -> Firebase
     -> Auth
     -> Firestore
     -> Storage
     -> Functions
     -> Security rules

Cloudflare Pages, Vercel, or Firebase Hosting
  -> public legal pages
  -> public support pages

Hostinger VPS
  -> optional future admin/support tooling
```

## Revisit Criteria

Reconsider Supabase or VPS after v1 if any of these become true:

- Firestore data model blocks required reporting or relational queries.
- Firebase cost grows faster than expected after real usage.
- A backoffice requires SQL-heavy workflows.
- Operational capacity exists for a custom backend.
- Store launch is complete and migration risk is lower.
