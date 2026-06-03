# CoParenting MX - Runbook De Lanzamiento En Stores

Este runbook convierte el MVP actual en una version movil lista para Apple App
Store y Google Play. Evita secretos y datos especificos de cuentas.

## Estado Local Actual

- El prototipo web compila desde la app Vite de la raiz.
- La app movil Expo vive en `apps/mobile`.
- Los perfiles EAS estan en `apps/mobile/eas.json`.
- Firestore Rules y Storage Rules tienen pruebas locales.
- Firebase Functions normaliza eventos de RevenueCat hacia entitlements
  familiares.
- La app movil inicia solicitudes backend-only de exportacion y eliminacion de
  cuenta.
- Hay plantillas publicas en `public/legal/` para privacidad, terminos,
  eliminacion de cuenta y soporte.
- Firebase Hosting puede servir el build `dist` para publicar las paginas
  legales si no hay otro dominio publico confirmado.
- Los gates de CI estan en `.github/workflows/ci.yml`.

## Cuentas Requeridas

- Cuenta Apple Developer Program.
- Cuenta Google Play Console.
- Cuenta Expo para EAS Build.
- Proyecto Firebase.
- Proyecto RevenueCat conectado a productos Apple y Google.

Antes de crear archivos locales con configuracion real, completar
`docs/external-data-checklist.md`.

La decision de infraestructura v1 esta documentada en
`docs/infrastructure-options.md`: Firebase queda como backend movil principal,
Cloudflare/Vercel/Firebase Hosting pueden servir legales, y Hostinger VPS queda
como opcion secundaria para soporte/backoffice.

Decision actual de legales:

- Responsable: `C&A Solutions`.
- Email publico: `contacto@caalisolutions.com`.
- Hosting elegido: Cloudflare Pages.
- Dominio recomendado: `https://coparentingmx.com`.

## Productos De Store

Crear un solo grupo de suscripciones en Apple y productos equivalentes en Google
Play:

| Plan | Product id | Precio | Trial | Entitlements |
| --- | --- | ---: | ---: | --- |
| Familiar Esencial | `essential_monthly` | `$99 MXN/mes` | 14 dias | `essential_access` |
| Familiar Plus IA | `plus_ia_monthly` | `$149 MXN/mes` | 14 dias | `essential_access`, `ai_access` |

Preferencia de lanzamiento: publicar solo `essential_monthly` primero, salvo que
el flujo IA ya tenga revision legal, de seguridad y de producto. Mantener
`plus_ia_monthly` preparado pero oculto si no esta listo.

## Setup Firebase

1. Crear proyecto Firebase.
2. Habilitar Firebase Auth con email/password.
3. Agregar app iOS con id `com.coparentingmx.app`.
4. Agregar app Android con package `com.coparentingmx.app`.
5. Crear Firestore y Storage.
6. Copiar `.firebaserc.example` a `.firebaserc` y configurar el project id real.
7. Copiar `apps/mobile/.env.example` a `apps/mobile/.env` y llenar el config
   publico de Firebase.
8. Configurar `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL` con la URL base publica donde
   viviran las paginas legales y de soporte.
9. Desplegar Functions, Firestore Rules, Storage Rules e indices.
10. Desplegar Hosting despues de `npm run build` si se usara Firebase Hosting
    para las paginas legales.
11. Configurar el secreto del webhook RevenueCat:

```bash
firebase functions:secrets:set REVENUECAT_WEBHOOK_AUTH_HEADER
```

## Setup RevenueCat

1. Crear proyecto RevenueCat.
2. Agregar apps iOS y Android.
3. Agregar productos:
   - `essential_monthly`
   - `plus_ia_monthly`
4. Agregar entitlements:
   - `essential_access`
   - `ai_access`
5. Vincular `essential_monthly` con `essential_access`.
6. Vincular `plus_ia_monthly` con `essential_access` y `ai_access`.
7. Crear offerings para que el paywall pueda mostrar planes.
8. Configurar el webhook hacia la Function `handleRevenueCatWebhook`.
9. Usar un header `Authorization` que coincida con
   `REVENUECAT_WEBHOOK_AUTH_HEADER`.

Importante: RevenueCat debe identificar al cliente como el `familyId` activo. El
codigo movil ya configura compras con `familyId` como `appUserID`.

## Flujo EAS Build

Ejecutar desde la raiz del repositorio:

```bash
npm run mobile:config
npm run mobile:eas:build:development
npm run mobile:eas:build:preview
npm run mobile:eas:build:production
npm run mobile:eas:submit:production
```

Los scripts EAS usan `npx --yes eas-cli@20.0.0`, asi que no requieren una
instalacion global de EAS. Si requieren login de Expo y credenciales reales de
Apple/Google.

Usar development build para pruebas sandbox de RevenueCat. Expo Go no basta
porque RevenueCat usa codigo nativo.

## Matriz De Pruebas Sandbox

- Usuario nuevo se registra.
- Usuario crea familia y primer perfil de hijo.
- Usuario inicia trial de 14 dias para `essential_monthly`.
- Webhook escribe `families/{familyId}/subscriptions/current`.
- Webhook guarda `payerUserId` desde el atributo RevenueCat
  `coparenting_purchaser_uid`.
- `payer` puede crear evento, gasto y solicitud de acuerdo.
- Crear eventos/gastos escribe auditoria y no permite escrituras directas de
  cliente en `events` o `expenses`.
- Crear/responder acuerdos escribe auditoria y no permite escrituras directas
  de cliente en `agreement_requests`.
- Rol gestor con Esencial puede subir recibo, documento o foto del diario, y la
  metadata aparece en la lista de archivos familiares.
- La subida registra auditoria `file.uploaded`; el cliente no puede crear
  metadata `files` directamente en Firestore.
- Segundo adulto entra por invitacion y no paga de nuevo.
- Segundo adulto no puede comprar una segunda suscripcion para la misma familia.
- Pagador familiar puede cambiar a un adulto entre `coParent`, `guardian` y
  `viewer` sin escritura directa de cliente.
- Pagador familiar puede desactivar a un adulto no-payer y la accion queda en
  auditoria.
- Con Esencial activo, solo el `payer` ve opcion de upgrade a Plus IA.
- Upgrade a `plus_ia_monthly` concede `ai_access` cuando las reglas de store lo
  permitan.
- Downgrade a `essential_monthly` quita `ai_access` segun el periodo de
  renovacion de store.
- Cancelacion mantiene acceso hasta `currentPeriodEndsAt`.
- Expiracion mueve la familia a modo lectura limitada.
- Otro adulto puede convertirse en payer tras expiracion o pago fallido.
- Restaurar compras recupera el entitlement familiar.

Nota local: para pruebas sin sandbox de stores, usar Firebase Emulators con
`EXPO_PUBLIC_USE_FIREBASE_EMULATORS=true` y el boton `Activar Esencial local`.
Ese acceso se bloquea automaticamente fuera del emulador y no sustituye pruebas
RevenueCat/Apple/Google antes de review.

## Checklist De Review En Stores

- URL de Politica de Privacidad viva y sin login.
- URLs legales publicas desplegadas:
  - `/legal/privacy.html`
  - `/legal/terms.html`
  - `/legal/delete-account.html`
  - `/legal/support.html`
- Eliminacion de cuenta iniciable desde la app.
- Flujo de soporte para exportacion/eliminacion documentado y operable.
- Precio, renovacion, trial y cancelacion explicados con claridad.
- Sin link de pago externo para desbloquear funciones digitales moviles.
- La app no vende la IA como mediacion legal.
- Si IA se activa despues, no da consejo legal ni aplica cambios sin
  confirmacion humana.
- Data Safety y App Privacy coinciden con los datos reales recolectados por
  Firebase, RevenueCat y cualquier herramienta de analitica.
- Capturas muestran flujos reales de la app, no solo marketing.
- Completar `docs/store-assets-checklist.md` antes de enviar metadata final.

## Gates De Release

No subir a stores hasta que todo pase:

```bash
npm run doctor
npm run build
npm run mobile:typecheck
npm --prefix functions test
npm run firebase:test:rules
npm audit --omit=dev --audit-level=high
npm --prefix apps/mobile audit --omit=dev --audit-level=high
npm --prefix functions audit --omit=dev --audit-level=high
```

`npm run doctor` fallara hasta que existan `.firebaserc`,
`apps/mobile/.env`, claves Firebase y claves RevenueCat reales.
Tambien advertira si `public/legal/*.html` conserva placeholders legales.
Tambien advertira si falta `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL`.

## Referencias Oficiales

- Expo EAS build profiles: https://docs.expo.dev/build/eas-json/
- Expo app config: https://docs.expo.dev/versions/latest/config/app/
- RevenueCat webhooks: https://www.revenuecat.com/docs/integrations/webhooks
- Apple auto-renewable subscriptions: https://developer.apple.com/app-store/subscriptions/
- Google Play subscriptions: https://support.google.com/googleplay/android-developer/answer/12154973
- Apple account deletion: https://developer.apple.com/support/offering-account-deletion-in-your-app/
- Google Play account deletion: https://support.google.com/googleplay/android-developer/answer/13327111
