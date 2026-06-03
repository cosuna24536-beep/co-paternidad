# CoParenting MX - Store Assets Checklist

Use this checklist before Apple App Store or Google Play review. Do not submit
screenshots or privacy answers that do not match the real production build.

## Launch Scope

- Launch plan: `Familiar Esencial` first.
- Visible product: `essential_monthly`, `$99 MXN/mes`, 14-day trial.
- Prepared but hidden until later review: `plus_ia_monthly`.
- No external web payment links for mobile digital unlocks.
- Children remain profiles/data only in v1.

## Required Public URLs

Recommended base URL: `https://coparentingmx.com`.

- Privacy policy: `/legal/privacy.html`
- Terms: `/legal/terms.html`
- Account and data deletion: `/legal/delete-account.html`
- Support: `/legal/support.html`

Before review:

- Complete `docs/external-data-checklist.md`.
- Confirm `coparentingmx.com` is purchased and connected to Cloudflare Pages.
- Confirm legal/support pages identify `C&A Solutions` and
  `contacto@caalisolutions.com`.
- Remove `noindex` only after legal text, support email, and business identity
  are final.
- Set `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL` to the public HTTPS base URL.
- Verify every URL loads without login on mobile and desktop.

## Screenshots

Capture screenshots from an EAS development or preview build with sandbox data:

- Welcome/configured state with Firebase and subscription ready.
- Account registration or sign-in screen.
- Family creation and active child profile.
- Esencial paywall/trial screen showing price and renewal context.
- Events list with at least one real family event.
- Expenses list with at least one MXN expense.
- Centro de Acuerdos with a pending request and response buttons.
- Family files section after uploading a receipt or document.
- Privacy and support section showing export/deletion request status.

Avoid screenshots that show:

- Placeholder legal text.
- Emulator-only access controls.
- Real minors' names, receipts, documents, or personal emails.
- Plus IA as available unless legal, safety, and product review are complete.

## Store Metadata

- App name: `CoParenting MX`.
- Subtitle/short description: focus on calendario, gastos, documentos and Centro
  de Acuerdos for family coordination.
- Subscription copy must mention family-level access, 14-day trial, monthly
  renewal, and cancellation through Apple or Google.
- Do not describe the product as legal mediation, custody advice, diagnosis, or
  automated dispute resolution.

## Privacy Disclosures

Match Apple App Privacy and Google Play Data Safety to the real implementation:

- Account identifiers and contact information.
- User-generated family coordination content.
- Financial information related to expenses and in-app purchases.
- Photos/files when users upload receipts, diary images, or documents.
- Billing state from RevenueCat and the stores.

If analytics, crash reporting, push notifications, or AI services are added
later, update this checklist and the public privacy policy before review.

## Final Gates

- `npm run doctor`
- `npm run build`
- `npm run mobile:typecheck`
- `npm run functions:build`
- `npm --prefix functions test`
- `npm run firebase:test:rules`
- `npm audit --omit=dev --audit-level=high`
- `npm --prefix apps/mobile audit --omit=dev --audit-level=high`
- `npm --prefix functions audit --omit=dev --audit-level=high`
