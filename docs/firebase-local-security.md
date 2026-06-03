# CoParenting MX - Firebase Local Security

## Objetivo

Este corte agrega reglas locales para Firestore y Storage, mas pruebas de reglas para validar acceso por familia y rol antes de conectar un Firebase real.

## Archivos

- `firebase.json`: configura emuladores y rutas de reglas.
- `firestore.rules`: reglas de acceso para familias, miembros, hijos, acuerdos, suscripciones, auditoria e invitaciones.
- `storage.rules`: reglas para archivos familiares.
- `firestore.indexes.json`: indices iniciales.
- `tests/firebase/firestore.rules.test.mjs`: pruebas de reglas Firestore.
- `tests/firebase/storage.rules.test.mjs`: pruebas de reglas Storage.
- `tests/firebase/run-rules-tests.mjs`: ejecuta ambas suites con los emuladores.
- `functions/src/index.ts`: operaciones backend para invitaciones, billing y auditoria.

## Requisito Local

Firebase Emulator con `firebase-tools@15` requiere **JDK 21 o superior**.

Verificar:

```bash
java -version
```

Este workspace puede usar un JDK portable en `.tools/jdk-21`. Los scripts
`firebase:emulators` y `firebase:test:rules` lo detectan automaticamente y lo
agregan a `JAVA_HOME`/`PATH` solo durante el comando. `.tools/` esta ignorado
por git.

## Comandos

```bash
npm run functions:build
npm run firebase:emulators
npm run firebase:test:rules
```

`npm run firebase:emulators` compila Functions antes de arrancar los
emuladores. Los scripts usan `npx --yes firebase-tools@15.18.0` para evitar
dejar `firebase-tools` como dependencia fija del proyecto.

## Prueba Local Del MVP Movil

Para probar la app movil contra emuladores sin Firebase/RevenueCat reales, crea
`apps/mobile/.env.local` con valores demo:

```bash
EXPO_PUBLIC_FIREBASE_API_KEY=demo-api-key
EXPO_PUBLIC_FIREBASE_AUTH_DOMAIN=demo-coparenting-mx.firebaseapp.com
EXPO_PUBLIC_FIREBASE_PROJECT_ID=demo-coparenting-mx
EXPO_PUBLIC_FIREBASE_STORAGE_BUCKET=demo-coparenting-mx.appspot.com
EXPO_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=000000000000
EXPO_PUBLIC_FIREBASE_APP_ID=1:000000000000:web:demo

EXPO_PUBLIC_REVENUECAT_IOS_API_KEY=
EXPO_PUBLIC_REVENUECAT_ANDROID_API_KEY=
EXPO_PUBLIC_PUBLIC_WEB_BASE_URL=
EXPO_PUBLIC_USE_FIREBASE_EMULATORS=true
```

Despues:

```bash
npm run firebase:emulators
npm run mobile:web
```

En la pantalla `Suscripcion familiar`, el boton `Activar Esencial local` aparece
solo si `EXPO_PUBLIC_USE_FIREBASE_EMULATORS=true`. Ese boton llama
`grantEmulatorEssentialAccess`, que solo funciona dentro de Firebase Emulators,
y desbloquea el MVP Esencial por 14 dias para pruebas locales.

Estado verificado: `npm run firebase:test:rules` pasa con 15 pruebas de reglas
Firestore y Storage usando el JDK portable.

## Politica De Seguridad

- Nadie anonimo puede leer datos familiares.
- Solo miembros activos pueden leer datos de su familia.
- Familia y miembros son backend-only para escritura directa. Cambios de rol y
  baja de adultos autorizados pasan por Cloud Functions con auditoria; no se
  puede cambiar/desactivar el rol `payer` ni al pagador de una suscripcion
  familiar vigente.
- `payer`, `coParent` y `guardian` pueden iniciar acciones core mediante
  Cloud Functions cuando existe `essential_access`.
- `viewer` solo lee.
- Los perfiles de hijos son backend-only para escritura; el cliente usa Cloud
  Function para crear perfiles y registrar auditoria.
- Eventos y gastos son backend-only por Cloud Functions para registrar auditoria
  de creacion.
- Las escrituras del Centro de Acuerdos son backend-only por Cloud Functions
  para registrar auditoria de creacion y respuesta.
- `subscriptions/current` es solo lectura para miembros y solo debe escribirse desde backend confiable.
- `audit_entries` es solo lectura para miembros y append-only desde backend.
- Invitaciones son backend-only por Cloud Functions. El cliente no puede leer ni escribir `family_invites`.
- Storage permite imagenes y PDF en `receipts`, `diary` y `docs`; bloquea
  outsiders, viewers escribiendo, carpetas no permitidas, tipos no permitidos y
  archivos de 10 MB o mas.
- La metadata de archivos familiares en Firestore es backend-only; el cliente
  sube el binario a Storage y despues usa Cloud Function `registerFamilyFile`
  para registrar metadata y auditoria. Miembros activos pueden leer metadata.

## Limitacion Actual

Las reglas ya pueden probarse localmente. Para pruebas end-to-end reales falta
configurar un proyecto Firebase, `apps/mobile/.env` y credenciales de
RevenueCat/stores.
