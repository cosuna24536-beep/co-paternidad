# CoParenting MX - Mobile MVP Phase 1

## Estado

Se agrego una app movil Expo en `apps/mobile` como base del MVP real para stores. El prototipo web se mantiene intacto en la raiz.

## Stack

- Expo SDK 56
- React Native 0.85
- TypeScript
- Firebase JS SDK
- RevenueCat `react-native-purchases`
- `expo-dev-client` para probar modulos nativos como RevenueCat

## Comandos

Desde la raiz:

```bash
npm run mobile:start
npm run mobile:android
npm run mobile:ios
npm run mobile:web
npm run mobile:config
npm run mobile:typecheck
npm run doctor
```

Desde `apps/mobile`:

```bash
npm run start
npm run android
npm run ios
npm run web
npm run config
npm run typecheck
```

`npm run doctor` revisa prerequisitos de ejecucion real: Java 21 para
emuladores, `.firebaserc`, `apps/mobile/.env`, claves de Firebase y RevenueCat,
asset del intro y dependencias instaladas. Si existe `.tools/jdk-21`, el doctor
lo acepta como Java valido aunque el Java global de Windows siga en version 8.

## Variables De Entorno

Copiar `apps/mobile/.env.example` a `apps/mobile/.env` y llenar valores reales cuando existan proyectos de Firebase y RevenueCat.

Las variables `EXPO_PUBLIC_*` no son secretos. Son visibles en el cliente. Las reglas de seguridad deben vivir en Firebase/backend.

`EXPO_PUBLIC_PUBLIC_WEB_BASE_URL` debe apuntar al sitio publico desplegado para
abrir desde la app las paginas `/legal/privacy.html`, `/legal/terms.html`,
`/legal/delete-account.html` y `/legal/support.html`.

## Decisiones Implementadas

- Bundle id inicial: `com.coparentingmx.app`.
- Esquema deep link: `coparentingmx`.
- Auth email/password preparado con Firebase Auth.
- Flujo inicial preparado:
  - registro/login
  - crear familia mediante Cloud Function `createFamilySpace`
  - generar codigo de invitacion
  - unirse con codigo
- La familia activa se guarda por usuario en AsyncStorage y tambien en
  `users/{uid}.activeFamilyId` para recuperarla despues de iniciar sesion.
- La app movil escucha perfiles reales en `families/{familyId}/children` y
  miembros en `families/{familyId}/members`.
- La seccion de adultos autorizados permite al pagador familiar cambiar roles
  no-payer (`coParent`, `guardian`, `viewer`) y desactivar accesos mediante
  Cloud Functions auditadas.
- El usuario puede seleccionar un perfil activo de hijo y crear perfiles
  adicionales si su rol es `payer`, `coParent` o `guardian`.
- Crear perfiles adicionales de hijo usa Cloud Function `createChildProfile`;
  el cliente no escribe `children` directamente.
- MVP Esencial permite crear datos core desde formularios reales:
  - eventos
  - gastos
  - solicitudes del Centro de Acuerdos
- Eventos y gastos se crean por Cloud Functions para registrar auditoria; el
  cliente no escribe `events` ni `expenses` directamente.
- MVP Esencial preparado para subir archivos familiares:
  - recibos
  - documentos
  - fotos del diario
- El Centro de Acuerdos movil ya lista solicitudes recientes y permite
  aceptar, rechazar o marcar contrapropuesta cuando la solicitud esta asignada
  al usuario actual y existe `essential_access`.
- Crear y responder solicitudes del Centro de Acuerdos usa Cloud Functions; el
  cliente no escribe `agreement_requests` directamente.
- Planes:
  - `essential_monthly`
  - `plus_ia_monthly`
- Entitlements:
  - `essential_access`
  - `ai_access`
- Hijos siguen como perfiles, no usuarios de app en v1.
- RevenueCat se configura solo si existe API key para la plataforma actual.
- RevenueCat usa `familyId` como `appUserID`, para que el webhook desbloquee la
  suscripcion familiar completa y no un usuario individual.
- La UI lee `families/{familyId}/subscriptions/current` y bloquea el core hasta
  que el backend confirme `essential_access`.
- Para pruebas locales con Firebase Emulators, la pantalla de suscripcion
  muestra `Activar Esencial local`; esa accion usa una Function protegida por
  `FUNCTIONS_EMULATOR` y no funciona en produccion.
- Firebase no se inicializa si faltan variables de entorno.

## Limitaciones Actuales

- El login real requiere llenar `apps/mobile/.env` con un proyecto Firebase.
- Firestore y Storage ya tienen reglas probadas localmente con
  `npm run firebase:test:rules`.
- La UI usa `expo-document-picker` para seleccionar imagenes/PDF y Firebase
  Storage para subirlos. La metadata se registra en
  `families/{familyId}/files` mediante Cloud Function `registerFamilyFile`, no
  con escritura directa del cliente.
- No hay compras reales todavia.
- El paywall carga offerings de RevenueCat cuando existen, puede iniciar compra
  de paquetes y restaurar compras. El desbloqueo sigue dependiendo del webhook
  y del documento backend de suscripcion.
- RevenueCat requiere development build; no basta Expo Go para validar compras nativas.
- La pantalla actual sigue siendo de fundacion tecnica, aunque ya modela familia
  activa, perfiles reales, miembros, suscripcion familiar y bloqueo de
  funciones core.
- Los perfiles EAS estan en `apps/mobile/eas.json`, pero no se puede generar ni
  subir un build real sin iniciar sesion en Expo y conectar las credenciales de
  Apple/Google.

## Siguiente Corte Recomendado

1. Seguir `docs/store-launch-runbook.md`.
2. Crear proyecto Firebase real y llenar `apps/mobile/.env`.
3. Desplegar Functions, Firestore Rules, Storage Rules e indices.
4. Crear products/offerings en Apple, Google y RevenueCat.
5. Configurar webhook RevenueCat con secreto real.
6. Probar registro, familia, invitaciones y compra en development build.
7. Completar privacidad, terminos, eliminacion/exportacion de cuenta y metadata
   de stores antes de review.

## Fuentes Oficiales

- Expo create project: https://docs.expo.dev/get-started/create-a-project/
- Expo environment variables: https://docs.expo.dev/guides/environment-variables/
- Expo EAS build profiles: https://docs.expo.dev/build/eas-json/
- Firebase Web setup: https://firebase.google.com/docs/web/setup
- RevenueCat Expo: https://www.revenuecat.com/docs/getting-started/installation/expo
