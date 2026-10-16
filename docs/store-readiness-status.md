# CoParenting MX - Store Readiness Status

Ultima revision local: 2026-10-16.

## Privacidad y Seguridad de los datos (2026-10-16)

- Publicadas en Firebase Hosting las páginas de privacidad, eliminación de
  cuenta y eliminación de registros: `https://coparentingmx-legal.web.app/`.
- El enlace de privacidad de Play Console y las declaraciones de eliminación
  quedaron guardadas como cambios pendientes de revisión; no se enviaron.
- Seguridad de los datos ahora incluye información personal adicional (fechas
  de nacimiento en perfiles familiares) y otra información financiera (gastos
  ingresados por usuarios).
- El cliente Flutter incluye un aviso destacado y consentimiento antes del
  primer envío de texto a Alibaba Cloud Model Studio. Esta modificación aún
  necesita nueva compilación Android antes de enviar las declaraciones a
  revisión.
- Las páginas de Términos y Soporte bajo `coparentingmx.com` siguen pendientes
  de revisar: el dominio no resuelve y los términos alojados en el sitio antiguo
  muestran un precio Esencial desactualizado.

## Estado

La base de codigo esta preparada para iniciar pruebas sandbox de Android/iOS,
pero la app no esta lista para enviar a stores hasta conectar cuentas,
credenciales y productos reales.

## Verificado Localmente

- `npm run mobile:config` genera configuracion Expo valida.
- `npm run mobile:check:release-version` valida version `1.0.0`,
  iOS build number: `1` y Android version code: `1`.
- `npm run mobile:check:env-example` valida que `.env.example` no tenga
  credenciales reales y mantenga flags seguros para stores.
- `npm run store:check:ignore-policy` valida que credenciales, perfiles,
  service accounts, `.firebaserc`, `.store-submission.env` y envs locales sigan
  ignorados por git.
- `npm run store:check:external-readiness` valida que los checklists externos
  conserven cuentas, dominio, productos, EAS, evidencia y flags de lanzamiento.
- `npm run store:check:submission-flags` valida que cada flag final de
  `.store-submission.env.example` siga en `false` y vinculado a evidencia.
- `npm run store:check:preflight-docs` valida que el runbook y el status
  mencionen los gates reales de `store:preflight` y `store:preflight:repo`.
- `npm run store:check:compliance` valida que las respuestas base de edad,
  contenido, cifrado/export compliance, tracking, derechos de contenido y pagos
  sigan alineadas con la app v1.
- `npm exec -- expo config --type introspect` desde `apps/mobile` no incluye
  modulos del dev launcher y marca `SYSTEM_ALERT_WINDOW` con `tools:node=remove`.
- `npm run build` compila el prototipo web y paginas publicas.
- `npm run store:check:legal-artifacts` valida que `dist/legal` incluya las
  paginas legales que se van a desplegar.
- `npm run store:check:assets-readiness` valida checklist de screenshots,
  metadata visual y restricciones de claims para stores.
- `npm run store:check:revenuecat-webhook` valida que Function, docs y
  evidencia mantengan el contrato del webhook RevenueCat.
- `npm run store:check:privacy-requests` valida exportacion/eliminacion de
  cuenta entre app movil, Functions, paginas legales, metadata y disclosures.
- `npm run mobile:typecheck` valida TypeScript de la app movil.
- `npm --prefix functions test` valida normalizacion de billing.
- `npm run firebase:test:rules` valida Firestore Rules y Storage Rules.
- `npm audit --omit=dev --audit-level=high` sin vulnerabilidades high.
- `npm --prefix apps/mobile audit --omit=dev --audit-level=high` sin
  vulnerabilidades high.
- `npm --prefix functions audit --omit=dev --audit-level=high` sin
  vulnerabilidades high.

## Readiness Implementado En Repo

- Config Expo con bundle/package `com.coparentingmx.app`.
- Perfiles EAS `development`, `preview`, `production` y `submit.production`
  declarados; `doctor` valida perfiles y scripts de build/submit.
- `apps/mobile/eas.json` exige `eas-cli >= 20.0.0`, alineado con los scripts
  `npx --yes eas-cli@20.0.0` usados para build, submit y env vars.
- `mobile:check:eas-store-config` valida que perfiles EAS, scripts EAS,
  bundle/package, versionado y evidencia de TestFlight/Google internal testing
  sigan alineados para builds Android/iOS.
- Scripts de deploy Firebase para rules, functions, hosting y deploy completo
  declarados; `doctor` valida que existan.
- `expo-dev-client` no esta en dependencias moviles ni en el config base; `doctor`
  valida ambos puntos. Los perfiles internos son standalone/internal builds para
  evitar permisos del dev launcher.
- Splash screen e iconos nativos declarados.
- App version: `1.0.0`, iOS build number: `1` y Android version code: `1`
  declarados y validados contra la evidencia de submission.
- Android bloquea `SYSTEM_ALERT_WINDOW`, un permiso de desarrollo innecesario
  para la app de store.
- Android deshabilita backup automatico (`allowBackup=false`) para reducir
  exposicion de datos familiares locales.
- iOS `usesNonExemptEncryption=false`.
- iOS deshabilita `NSAllowsArbitraryLoads` en App Transport Security; solo se
  conserva excepcion local para desarrollo.
- iOS `privacyManifests` declarado para required-reason APIs detectadas en
  React Native, AsyncStorage y Expo SDK.
- `mobile:introspect:check` valida el manifest nativo generado por Expo antes
  de EAS.
- `mobile:introspect:check` tambien protege la allowlist de permisos nativos:
  internet, vibracion, storage legacy limitado a Android <=32 y remocion de
  `SYSTEM_ALERT_WINDOW`; falla si aparecen permisos sensibles de camara,
  microfono, ubicacion, contactos, calendarios o fotos sin actualizar privacy.
- `doctor` valida identidad nativa, splash, privacy manifest y que no haya
  archivos sensibles trackeados.
- `.firebaserc` real queda ignorado por git; solo se versiona
  `.firebaserc.example`, y `doctor` valida que el project id real no sea
  placeholder antes de submission.
- `store:bootstrap:local-env` crea de forma idempotente `.firebaserc`,
  `apps/mobile/.env` y `.store-submission.env` desde ejemplos sin sobrescribir
  archivos locales existentes.
- `store:bootstrap:local-env` tambien agrega flags faltantes a
  `.store-submission.env` cuando el ejemplo versionado crece, conservando los
  valores existentes.
- `store:status` resume pendientes externos de Firebase, RevenueCat, flags de
  launch y evidencia de submission sin exponer secretos.
- `store:eas:env-template` imprime comandos EAS para `development`, `preview` y
  `production` desde `apps/mobile/.env.example` sin leer ni mostrar secretos.
- `store:check:ignore-policy` hace fallar el preflight si se remueve una regla
  de `.gitignore` que protege secretos o evidencia local de stores.
- `store:check:external-readiness` protege la guia de trabajo externo que falta
  para submission: cuentas Apple/Google/Expo/Firebase/RevenueCat, dominio
  publico, productos sandbox, EAS envs, evidencia privada y decision Esencial v1.
- `store:check:submission-flags` evita que el repo trate como lista la
  submission sin evidencia real para:
  `STORE_PUBLIC_LEGAL_URLS_VERIFIED`, `STORE_FIREBASE_DEPLOYED`,
  `STORE_REVENUECAT_WEBHOOK_CONFIGURED`, `STORE_PRODUCTS_CONFIGURED`,
  `STORE_EAS_DEVELOPMENT_BUILD_TESTED`, `STORE_EAS_PRODUCTION_BUILD_CREATED`,
  `STORE_COMPLIANCE_ANSWERS_REVIEWED`, `STORE_REVIEW_PACKAGE_PREPARED` y
  `STORE_SANDBOX_PURCHASE_TESTED`.
- `store:check:preflight-docs` evita que `docs/store-launch-runbook.md` y este
  status queden atras respecto al orden real de `scripts/store-preflight.mjs`.
- `mobile:check:env-example` exige que los valores Firebase/RevenueCat del
  ejemplo queden vacios, que `EXPO_PUBLIC_PUBLIC_WEB_BASE_URL` apunte a
  `https://coparentingmx.com`, y que emuladores, Plus IA y diagnosticos tecnicos
  salgan en `false` al copiar el ejemplo.
- `store:preflight` orquesta los gates de submission; `store:preflight:repo`
  permite validar el repo sin credenciales externas, incluyendo audits de
  dependencias de produccion.
- `store:check:legal-artifacts` corre despues de `npm run build` para probar
  que `privacy`, `terms`, `delete-account`, `support` y `legal.css` quedaron en
  el artefacto final, sin `noindex` y con `Ultima actualizacion: 2026-06-05.`.
- `store:check:assets-readiness` protege el plan de screenshots y copy de
  ficha contra placeholders, diagnosticos tecnicos, datos reales de menores,
  claims legales/diagnosticos y promocion prematura de Plus IA.
- `store:check:assets-readiness` tambien exige una plantilla de manifest de
  screenshots para capturar slots iOS/Android sin commitear imagenes privadas.
- `store:check:billing-consistency` valida que `essential_monthly`,
  `plus_ia_monthly`, `essential_access`, `ai_access`, precios y nombres de plan
  sigan alineados entre mobile, web prototype, Functions y docs de stores.
- `store:check:revenuecat-webhook` protege el contrato de `handleRevenueCatWebhook`:
  secret `REVENUECAT_WEBHOOK_AUTH_HEADER`, header `Authorization`, `POST`,
  `familyId` como `app_user_id`, atributos de comprador y escritura backend de
  `families/{familyId}/subscriptions/current`.
- `store:check:privacy-requests` protege el flujo de privacidad para review:
  reautenticacion antes de eliminar cuenta, solicitudes backend-only,
  exportacion de datos, URL publica de eliminacion, aviso de que la eliminacion
  no cancela suscripcion y accion para gestionar suscripcion Apple/Google.
- CI ejecuta `npm run store:preflight:repo`; el doctor completo queda reservado
  para el entorno con credenciales reales antes de submission.
- RevenueCat preparado para usar `familyId` como `appUserID`.
- Backend valida eventos RevenueCat antes de escribir estado de suscripcion.
- Reglas de Firestore/Storage bloquean escrituras core sin acceso Esencial
  usable.
- Upload de archivos borra el objeto de Storage si falla el registro backend.
- Eliminacion de cuenta requiere reautenticacion con password antes de
  registrar la solicitud.
- Legal pages publicas ya no estan marcadas `noindex`.
- `doctor` valida que paginas legales publicas incluyan responsable, contacto,
  suscripcion, eliminacion de cuenta, soporte, proveedores y URLs publicas de
  store metadata.
- Metadata de App Store / Google Play documentada.
- `doctor` valida URLs publicas y limites comunes de metadata de Apple/Google
  para subtitle, promotional text, keywords y descripciones.
- Draft de Apple App Privacy y Google Play Data Safety documentado en
  `docs/store-privacy-disclosures.md`.
- Checklist de compliance para App Store Connect y Google Play Console
  documentado en `docs/store-compliance-questionnaire.md`.
- Guia operativa para configurar Firebase, RevenueCat, secretos y EAS sin
  commitear credenciales documentada en
  `docs/store-external-environment-setup.md`.
- Checklist final de evidencia para App Store, Google Play, Firebase,
  RevenueCat, URLs publicas y pruebas sandbox documentado en
  `docs/store-submission-evidence.md`.
- Plantilla publica para preparar notas privadas de Apple/Google Review sin
  commitear cuentas sandbox documentada en
  `docs/store-review-package-template.md`.
- `npm run doctor` exige `.store-submission.env` con flags no-secretas antes de
  considerar lista la submission real.
- UI de store oculta diagnosticos tecnicos salvo modo interno.
- La UI de compras muestra productos reconocidos de RevenueCat. Confirmar que
  el offering incluya Esencial mensual y Plus mensual/anual con precios y
  pruebas correctos.

## Pendiente Externo

`npm run doctor` debe quedar completamente verde antes de submission. Al
momento siguen pendientes:

- Crear `.firebaserc` con el project id real.
- Ejecutar `npm run store:bootstrap:local-env` si los archivos locales no
  existen, y reemplazar placeholders por valores reales.
- Llenar `apps/mobile/.env` con Firebase real:
  - `EXPO_PUBLIC_FIREBASE_API_KEY`
  - `EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN`
  - `EXPO_PUBLIC_FIREBASE_PROJECT_ID`
  - `EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET`
  - `EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID`
  - `EXPO_PUBLIC_FIREBASE_APP_ID`
- Llenar RevenueCat real:
  - `EXPO_PUBLIC_REVENUECAT_IOS_API_KEY`
  - `EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY`
- Configurar secret Firebase:
  - `REVENUECAT_WEBHOOK_AUTH_HEADER`
- Crear productos sandbox:
  - `essential_monthly`
  - `plus_ia_monthly` y `plus_ia_yearly` disponibles con sus ofertas verificadas.
- Desplegar paginas legales en `https://coparentingmx.com`.
- Ejecutar EAS development build y pruebas sandbox en dispositivo.
- Subir iOS a TestFlight y revisar correos de App Store Connect sobre privacy
  manifest o required-reason APIs faltantes.
- Preparar paquete privado de review para Apple/Google con cuenta sandbox,
  instrucciones de acceso, notas de suscripcion familiar y contacto de
  escalamiento.
- Confirmar en App Store Connect y Google Play Console que edad/audiencia,
  contenido, cifrado/export compliance, tracking, derechos y pagos coincidan
  con `docs/store-compliance-questionnaire.md`.
- Completar Data Safety / App Privacy con los datos reales del build final.

## Proximo Corte

Despues de llenar credenciales reales:

```bash
npm run store:preflight
npm run mobile:eas:build:development
```

Usar `docs/store-external-environment-setup.md` para llenar `.firebaserc`,
`apps/mobile/.env`, secretos Firebase y variables EAS de development, preview y
production.

Con development build instalado:

1. Registrar adulto con email/password.
2. Crear familia y perfil de hijo.
3. Comprar/iniciar trial `essential_monthly` en sandbox.
4. Confirmar webhook RevenueCat y documento
   `families/{familyId}/subscriptions/current`.
5. Crear evento, gasto, acuerdo y archivo familiar.
6. Invitar segundo adulto y confirmar que no paga otra suscripcion.
7. Solicitar exportacion y eliminacion de cuenta.
