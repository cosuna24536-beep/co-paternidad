# CoParenting MX - Store Submission Metadata

Use this file as the working source for Apple App Store Connect and Google Play
Console metadata. Keep it aligned with the build submitted for testing, public
legal pages, RevenueCat products and data actually processed by the API and its
service providers. Firebase Hosting serves the legal pages only.

## Launch Identity

- App name: `CoParenting MX`
- Bundle ID: `com.coparentingmx.app`
- Android package: `com.coparentingmx.app`
- Public website base URL: `https://coparentingmx-legal.web.app`
- Support email: `contacto@caalisolutions.com`
- Trade name: `C&A Solutions` (not a legal entity; do not identify it as the
  legal controller in the privacy notice).
- Launch plans:
  - `Gratis`: $0 permanente, coordinación básica sin IA; anuncios planeados,
    todavía no integrados.
  - `Familiar Esencial`: $69.00 MXN / mes (14 días de prueba, 10 consultas IA por familia/mes después de la prueba).
  - `Familiar Plus IA (Mensual)`: $139.00 MXN / mes (10 días de prueba, 10 consultas IA en trial y 25 al mes después).
  - `Familiar Plus IA (Anual)`: $999.00 MXN / año (10 días de prueba, 10 consultas IA en trial y 25 al mes después).

## Public URLs

- Privacy policy: `https://coparentingmx-legal.web.app/legal/privacy.html`
- Terms: `https://coparentingmx-legal.web.app/legal/terms.html`
- Account and data deletion: `https://coparentingmx-legal.web.app/legal/delete-account.html`
- Support: `https://coparentingmx-legal.web.app/legal/support.html`

## Apple App Store Connect Draft

Detailed App Privacy draft answers live in
`docs/store-privacy-disclosures.md`. Keep both files aligned before submission.

### Subtitle

Calendario y acuerdos

### Promotional Text

Coordina calendario, gastos, documentos y acuerdos familiares con acceso por
familia, roles de adultos autorizados y solicitudes de privacidad desde la app.

### Description

CoParenting MX ayuda a adultos autorizados a coordinar informacion familiar en
un solo espacio compartido.

Organiza eventos, gastos, recibos, documentos, perfiles de hijos y solicitudes
del Centro de Acuerdos con un modelo de acceso familiar. Una sola suscripcion
desbloquea el espacio familiar para adultos autorizados, sin requerir que cada
co-padre compre otro plan.

Funciones principales:

- Calendario y eventos familiares.
- Gastos compartidos en MXN.
- Centro de Acuerdos para solicitudes estructuradas.
- Recibos, documentos y fotos del diario familiar.
- Roles de acceso para payer, coParent, guardian y viewer.
- Solicitudes de exportacion y eliminacion de cuenta desde la app.

CoParenting MX no sustituye asesoria legal, psicologica, medica ni familiar. El
Centro de Acuerdos organiza solicitudes y respuestas; los adultos son
responsables de revisar y confirmar sus decisiones.

### Keywords

coparenting, crianza, familia, calendario, gastos, acuerdos, documentos,
custodia, padres, Mexico

### Subscription Review Notes

Configured Play products (verify status again before review):

- `essential_monthly`: Familiar Esencial, `$69 MXN/mes`, prueba de 14 días,
  `essential_access`.
- `plus_ia_monthly`: Familiar Plus mensual, `$139 MXN/mes`, prueba de 10 días,
  `essential_access` y `ai_access`.
- `plus_ia_yearly`: Familiar Plus anual, `$999 MXN/año`, prueba de 10 días,
  `essential_access` y `ai_access`.
- Cuotas IA: Esencial 10 por mes; Plus 25 por mes y máximo 10 durante la prueba.
- Alcance: una suscripción cubre el espacio familiar.

Prepared but hidden until later review:

- Product ID: `plus_ia_monthly`
- Entitlements: `essential_access`, `ai_access`
- Make Gratis, Esencial and Plus visible in the offering after verifying
  products, prices, trial periods and quotas in the store consoles.

### App Review Notes

- The app creates adult accounts with email/password.
- Account deletion can be initiated inside the app under `Configuración > Cuenta`.
- A public deletion URL is available at `/legal/delete-account.html`.
- Users are told that account deletion does not cancel Apple/Google
  subscriptions automatically.
- The app includes a `Gestionar suscripcion` action that opens Apple or Google
  subscription management depending on platform.
- Children are profiles/data only in v1. They do not sign in, message, vote or
  receive notifications.
- There are no external web payment links for digital unlocks.
- Plus IA includes 25 calls/month and up to 10 during its 10-day trial.

Local guard: `npm run mobile:check:store-review-flows` keeps these review notes
aligned with the mobile UI by checking for account deletion, data export,
subscription management and public legal-link entry points.

## Google Play Console Draft

### Short Description

Calendario, gastos, documentos y acuerdos para coordinar la crianza familiar.

### Full Description

CoParenting MX ayuda a adultos autorizados a coordinar informacion familiar en
un espacio compartido.

Con Familiar Esencial puedes organizar calendario, gastos, recibos, documentos,
perfiles de hijos y solicitudes del Centro de Acuerdos. La suscripcion es por
familia: un adulto paga y los adultos autorizados pueden usar el espacio sin
comprar otra suscripcion.

Funciones principales:

- Calendario familiar.
- Gastos compartidos en MXN.
- Centro de Acuerdos con solicitudes estructuradas.
- Recibos, documentos y fotos del diario familiar.
- Roles de acceso para adultos autorizados.
- Exportacion y eliminacion de cuenta desde la app.

CoParenting MX no ofrece asesoria legal, psicologica, medica ni familiar. Los
adultos son responsables de revisar y confirmar cualquier decision.

### Data Safety Draft

Detailed Google Play Data Safety draft answers live in
`docs/store-privacy-disclosures.md`. Keep both files aligned before submission.

Declare only what the production build actually collects. Current planned v1:

| Data category | Collected | Shared | Purpose |
| --- | --- | --- | --- |
| Name | Yes | No | Account management and family display. |
| Email address | Yes | No | Authentication, support and privacy requests. |
| User IDs | Yes | No | Authentication, authorization and audit trail. |
| Other personal information | Yes | No | Optional child/family profile details such as a date of birth. |
| User-generated content | Yes | No | Events, agreements, family notes and documents. |
| Photos/videos | Yes, if uploaded | No | Receipts, diary photos and family documents. |
| Files/docs | Yes, if uploaded | No | Receipts and family document storage. |
| Purchase history / subscription state | Yes | No* | App functionality and statistics for subscription events via RevenueCat/stores. |
| Financial info | Yes, app-entered expenses only | No | Shared family expense tracking. |

*RevenueCat's Google Play Data Safety guide requires the purchase-history type
and recommends the purposes App functionality and Analytics (shown as
Estadísticas in the Spanish form). Keep “No” for sharing only after confirming
that RevenueCat's project has no integrations that send data to non-service
providers.

The app includes an AI chat path that sends user text to Alibaba Cloud Model
Studio (Qwen) when the backend feature is enabled. Include AI input under
Messages / Other messages from the app and describe the provider, data and
retention in the privacy policy. The app includes a first-use disclosure and
consent prompt in the local AAB `1.0.9+31`; that AAB has not been uploaded to
Play. The standard provider policy allows up to 30-day retention. No separate
analytics SDK, crash diagnostics, push
notifications or advertising data unless those providers are added to the
production build.

### Account Deletion Data Safety

- In-app path: `Configuración` > `Cuenta` > `Eliminar cuenta`.
- Web resource: `https://coparentingmx-legal.web.app/legal/delete-account.html`.
- Selected-data deletion: `https://coparentingmx-legal.web.app/legal/delete-data.html`.
- The page references CoParenting MX and C&A Solutions, gives a support email,
  explains what data may be deleted or retained, and explains subscription
  cancellation.

## Screenshot Plan

Capture from the current Flutter app with sandbox/test data only.
Avoid emulator-only controls unless screenshots are explicitly for internal
testing.

Required scenario set:

1. Welcome screen with calendar, expenses, agreements and family scope visible.
2. Registration or sign-in screen.
3. Family creation with one child profile.
4. Familiar Esencial subscription screen showing price, trial and family scope.
5. Calendar/events list with one realistic event.
6. Expenses list with one MXN expense.
7. Centro de Acuerdos with a pending request and response actions.
8. Family files after one receipt or document upload.
9. Privacy and support showing export/delete account actions and legal links.

Do not use real minors' names, receipts, emails, legal documents or private
addresses in screenshots.

## Official References

- Apple account deletion:
  https://developer.apple.com/support/offering-account-deletion-in-your-app/
- Google Play account deletion:
  https://support.google.com/googleplay/android-developer/answer/13327111
- Apple subscriptions:
  https://developer.apple.com/app-store/subscriptions/
- Google Play subscriptions:
  https://support.google.com/googleplay/android-developer/answer/12154973
