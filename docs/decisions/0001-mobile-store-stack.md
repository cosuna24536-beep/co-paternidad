# ADR-0001: Stack Movil Para Suscripcion Familiar

## Estado
Aceptado

## Fecha
2026-05-30

## Contexto

CoParenting MX necesita una ruta movil para Apple App Store y Google Play con
suscripcion familiar. El primer plan pagado es `Familiar Esencial` con trial de
14 dias. Un futuro `Familiar Plus IA` puede agregar `ai_access`, pero la app
debe funcionar sin IA en v1.

La app maneja datos sensibles de familia, menores, recibos, documentos,
invitaciones y billing. El gating de UI no basta; las reglas backend deben
controlar el acceso.

## Decision

Usar Expo para la app movil, Firebase para auth/datos/functions/storage, y
RevenueCat para orquestar suscripciones in-app cross-platform.

El `appUserID` de RevenueCat es el `familyId` activo, no el id individual del
usuario. Los eventos webhook de RevenueCat se normalizan con Firebase Functions
en `families/{familyId}/subscriptions/current`. Firestore y Storage Rules
exigen entonces `essential_access` usable para escrituras core.

Los perfiles EAS viven en `apps/mobile/eas.json`:

- `development`: development client interno.
- `preview`: build candidata interna APK/TestFlight.
- `production`: build de stores.

CI ejecuta build web, typecheck movil, tests de Functions, tests de
Firestore/Storage Rules y audits de dependencias de produccion.

## Alternativas Consideradas

### StoreKit Y Google Play Billing Directo

- Pros: control maximo.
- Cons: mas codigo por plataforma, validacion de recibos y edge cases de ciclo
  de suscripcion.
- Rechazado para v1 porque frena entrega y aumenta riesgo de billing.

### Stripe Mobile Checkout Para Desbloqueo Digital

- Pros: flujo web conocido.
- Cons: no es apropiado para desbloquear funciones digitales dentro de apps
  moviles Apple/Google.
- Rechazado para lanzamiento en stores.

### Apple Family Sharing Como Modelo De Producto

- Pros: sharing nativo del ecosistema Apple.
- Cons: no representa roles de CoParenting MX, auditoria ni paridad Android.
- Rechazado como modelo de acceso familiar de la app.

## Consecuencias

- Los productos deben existir en Apple, Google y RevenueCat antes de validar
  sandbox.
- Firebase Functions necesita el secreto real `REVENUECAT_WEBHOOK_AUTH_HEADER`
  antes de desbloquear familias por billing.
- Otro adulto puede usar una familia pagada sin comprar otra suscripcion porque
  el acceso se controla por membresia familiar mas entitlement backend.
- El lanzamiento real no esta completo hasta verificar compras sandbox,
  entrega de webhooks, eliminacion de cuenta, disclosures de privacidad y
  metadata de stores.
