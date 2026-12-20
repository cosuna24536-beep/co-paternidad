# Firebase App Check en modo monitoreo — CoParenting MX

Estado: **solo monitoreo** (2026-12-20). App Check se activa en la app Flutter y empieza a emitir tokens de atestación, pero **no hay enforcement en ningún servicio** (Firebase Console, Firestore, Storage, Functions, Auth, Remote Config ni el API propio). Ningún usuario real puede quedar bloqueado por App Check en esta fase.

Implementación: [`apps/mobile-flutter/lib/services/app_check_service.dart`](../apps/mobile-flutter/lib/services/app_check_service.dart), llamado desde [`apps/mobile-flutter/lib/main.dart`](../apps/mobile-flutter/lib/main.dart) justo después de `Firebase.initializeApp()`.

> Regla de seguridad: este documento no contiene tokens, claves, huellas ni site keys. Los tokens de debug se registran solo en Firebase Console y nunca se pegan en el repo, chats, capturas o logs de la app.

---

## 1. Versiones y compatibilidad

| Paquete | Restricción en `pubspec.yaml` | Versión resuelta en `pubspec.lock` | Notas |
| :--- | :--- | :--- | :--- |
| `firebase_core` | `^5.1.0` | `5.1.0` | Base de todos los plugins Firebase. |
| `firebase_app_check` | `^0.5.1` | `0.5.1` | **Ya estaba declarado** en `pubspec.yaml` antes de esta fase; no se cambió la restricción. Compatible con `firebase_core 5.1.0`. |
| `firebase_app_check_platform_interface` | transitivo | `0.5.1+3` | Interfaz de proveedores (`AndroidDebugProvider`, `AndroidPlayIntegrityProvider`, `AppleDebugProvider`, `AppleAppAttestWithDeviceCheckFallbackProvider`, etc.). |
| `firebase_app_check_web` | transitivo | `0.3.1+3` | No se usa todavía (web omitido). |

- Flutter `3.47.0` / Dart `3.13.0`.
- `flutter pub outdated` reporta `firebase_app_check 0.5.3` disponible. **No se adoptó en esta fase** a propósito: subir `firebase_app_check` arrastra `firebase_core` a `5.3.0` y al resto de plugins Firebase (Remote Config, Performance, In-App Messaging, Messaging, Crashlytics, Analytics), lo que amerita una actualización de dependencias aparte y su propia verificación. `0.5.1` ya está compilando y publicado en `1.2.8+62`.
- El plugin Android de `firebase_app_check 0.5.1` ya incluye `firebase-appcheck-playintegrity` y `firebase-appcheck-debug` (no requiere plugins Gradle extra; se preserva AGP 9.0.1 / R8 / flags Kotlin actuales).

---

## 2. Cómo está implementado

### 2.1 Arranque tolerante a fallos

`main.dart`:

```dart
await Firebase.initializeApp();
// App Check en modo monitoreo (sin enforcement). Si falla o expira, sigue.
await activateAppCheck();
```

`activateAppCheck()`:

- Espera como máximo **5 s** (`defaultAppCheckTimeout`) a que termine `activate()`; si expira, continúa.
- Envuelve todo en `try/catch`: si Firebase no está inicializado, si la plataforma no tiene proveedor o si el plugin lanza un error, **no se propaga**, devuelve `false` y la app sigue su arranque normal.
- Log discreto con prefijo `[AppCheck]`: solo indica si activó, el modo (`debug`/`release`) y la plataforma, o el tipo/código del error (`FirebaseException: <code>` / nombre del tipo). **Nunca** imprime tokens, claves ni mensajes crudos del SDK.

### 2.2 Proveedor por plataforma y modo

La decisión vive en `AppCheckProviderConfig` y se prueba sin plataforma real:

| Plataforma | Build debug (`kDebugMode`) | Build release / profile | Notas |
| :--- | :--- | :--- | :--- |
| Android | `AndroidDebugProvider` | `AndroidPlayIntegrityProvider` (Play Integrity) | La elección depende del modo de compilación, no de la firma. |
| iOS / macOS | `AppleDebugProvider` | `AppleAppAttestWithDeviceCheckFallbackProvider` | App Attest en iOS 14+ / macOS 14+; si no está disponible, cae a DeviceCheck. |
| Web | Omitido | Omitido | Sin site key de reCAPTCHA configurada; no se llama `activate()` ni se inventa clave. |
| Windows / Linux | Omitido | Omitido | Windows solo admite proveedor debug con token explícito; fuera de alcance. |

> Nota sobre Android: `android/app/build.gradle.kts` firma también la variante `debug` con la configuración de release. Aun así, en builds debug el código usa `AndroidDebugProvider` por `kDebugMode`, de modo que Play Integrity solo se usa en builds release.

---

## 3. Qué registrar en Firebase Console (pendiente, lo hace Cesar)

Proyecto Firebase de CoParenting MX. Registrar la app **no activa enforcement**; solo permite que App Check reconozca los tokens.

### 3.1 Android (`com.coparentingmx.app`) — Play Integrity

1. **Vincular Play Integrity API al proyecto Firebase** (si no está hecho): Play Console → tu app → **Integridad de la app** → sección **Play Integrity API** → **Vincular proyecto de Cloud** → elegir el mismo proyecto de Google Cloud/Firebase de CoParenting MX. Sin este vínculo Play Integrity devuelve error.
2. **Registrar la app en App Check**: Firebase Console → **Seguridad** → **App Check** → pestaña **Apps** → app Android `com.coparentingmx.app` → proveedor **Play Integrity**.
3. La consola pide una o varias **huellas SHA-256** del certificado de firma:
   - **Producción (obligatoria)**: certificado de firma de **Play App Signing** (Play Console → **Integridad de la app** → **Firma de apps de Play** → certificado de firma de la app). No es el certificado de subida.
   - **Builds locales / debug**: huella SHA-256 del keystore de subida, que es el mismo que firma debug y release en local. Se obtiene sin exponer contraseñas con `cd apps/mobile-flutter/android && .\gradlew signingReport` (variantes `debug` y `release`; copiar solo la línea `SHA-256`).
   - No pegar estas huellas en este repo ni en chats; no son secretas, pero no hacen falta aquí.
4. Guardar. Dejar los ajustes avanzados de Play Integrity **por defecto** (exigen `PLAY_RECOGNIZED`, que cumplen las instalaciones/actualizaciones desde Google Play; los APK instalados por fuera de Play no lo cumplen, y eso es esperado en monitoreo).

### 3.2 Token de debug para desarrollo (Android)

Los builds debug usan `AndroidDebugProvider`, que **no** pasa por Play Integrity. El SDK genera un token de debug por dispositivo/instalación y lo muestra en `logcat` (eso lo hace el propio SDK, no nuestro código):

1. Instalar/abrir un build debug en el teléfono de pruebas y mirar el log del SDK: `adb logcat -s FirebaseAppCheck` (buscar la línea que empieza con `Enter this debug secret into the allow list...`).
2. Firebase Console → **App Check** → **Apps** → app Android → menú **⋮** → **Manage debug tokens** → **Add debug token** (nombre, p. ej. `A55 debug Cesar`) → pegar el token → **Save**.
3. Crear un token por dispositivo/desarrollador/CI que lo necesite; revocarlo o borrarlo cuando ya no se use. Si el token no está registrado, la obtención de token falla; con el modo monitoreo la app no se bloquea y solo se ve el aviso discreto `[AppCheck]`.
4. **No** compartir el token en issues, capturas ni commits. El código no lleva `debugToken` embebido (hay una prueba que lo vigila).

### 3.3 iOS / macOS — App Attest con respaldo DeviceCheck (preparado, no operativo aún)

`apps/mobile-flutter/ios/` existe como plantilla de Xcode, pero **no** tiene `Podfile` ni `GoogleService-Info.plist` y Firebase no está inicializado en iOS; además el proyecto no se compila en este entorno Windows. Por eso el código ya queda listo y la configuración se pospone:

1. Registrar la app iOS en el proyecto Firebase y añadir `GoogleService-Info.plist` a `Runner`; ejecutar `pod install` en un Mac.
2. En Xcode → target `Runner` → **Signing & Capabilities** → añadir **App Attest** (y **DeviceCheck** para el respaldo).
3. Firebase Console → **App Check** → **Apps** → app iOS → proveedor **App Attest**.
4. Debug en iOS: `AppleDebugProvider` muestra el token en la consola de Xcode; registrarlo en **Manage debug tokens** de la app iOS.
5. No activar enforcement.

### 3.4 Web — reCAPTCHA (solo documentado)

`apps/mobile-flutter/web/` existe, pero no hay configuración web de Firebase ni site key; la activación se omite. Si en el futuro se publica web:

- Registrar la app web en Firebase Console → **App Check** → **Apps** → Web → proveedor **reCAPTCHA Enterprise** (o v3).
- Pasar la site key como configuración de compilación (`--dart-define`), nunca escrita en el repo, y añadir `providerWeb: ReCaptchaEnterpriseProvider(siteKey)` en ese momento.
- reCAPTCHA Enterprise tiene 10,000 evaluaciones al mes sin costo; por encima se cobra.

---

## 4. Cómo revisar métricas y cuánto esperar

Antes de pensar en enforcement hay que mirar las métricas de solicitudes de App Check.

1. **Qué mide App Check**: solo productos que App Check protege (Authentication, SQL Connect, Cloud Firestore, Realtime Database, Cloud Storage, Cloud Functions invocables, AI Logic, Maps JS, Places, Google Identity y backends propios que verifiquen el token). Según la documentación vigente, Crashlytics, Analytics, FCM, Remote Config, Performance e In-App Messaging **no** aparecen como servicios protegidos por App Check.
2. **Implicación para CoParenting MX hoy**: la app usa Fastify/PostgreSQL propio y, de Firebase, solo Crashlytics, Analytics, FCM, Remote Config, Performance e In-App Messaging. El API propio **no** verifica tokens de App Check en esta fase. Por lo tanto, es normal que el panel de métricas de App Check salga vacío o sin tráfico relevante aunque los tokens se estén emitiendo; habrá métricas reales cuando exista un servicio protegido o cuando el backend empiece a verificar tokens (fase posterior, ver `docs/google-cloud-billing-and-production-readiness-review.md`, P2).
3. **Dónde se vería**: Firebase Console → **App Check** → **APIs** (por producto protegido). Categorías: **Verified** (token válido), **Outdated client** (sin token, versiones antiguas), **Unknown origin** (sin token y sin pinta de SDK), **Invalid** (token inválido).
4. **Cuánto esperar**: las métricas de App Check pueden tardar horas en consolidarse (hasta ~24 h). Para decidir un enforcement real se necesitan **al menos 7–14 días** tras el despliegue al 100 % de una versión con App Check, y que **≥ 95 %** de las solicitudes recientes sean **Verified**. Al inicio dominará **Outdated client** por usuarios con versiones anteriores.
5. **TTL**: los tokens duran **1 hora** por defecto en Android/Play Integrity y el SDK los renueva a mitad del TTL. No se cambió el TTL.

---

## 5. Qué NO aplicar todavía (y por qué)

- **No activar enforcement** en Firestore, Storage, Functions, Auth, Remote Config ni en ningún servicio. Razones: (a) hoy no hay métricas que demuestren que el 100 % de usuarios reales obtiene token válido; (b) versiones antiguas de la app y builds sin App Check dejarían de funcionar de golpe; (c) iOS y web no están configurados; (d) APK release instalados fuera de Play no obtienen `PLAY_RECOGNIZED`.
- **No verificar tokens en el API Fastify** en esta fase (no tocar backend, BD, RLS ni reset de contraseña). Requiere `getLimitedUseToken`, verificación con Firebase Admin y su propio modo observación.
- **No crear claves, site keys ni reCAPTCHA** en código; no tocar la consola más allá de registrar apps y tokens de debug.
- **No poner `debugToken` en el código** ni compartir tokens de debug.
- **No cambiar** los ajustes avanzados de Play Integrity ni el TTL mientras se recopilan métricas.

---

## 6. Riesgos y límites conocidos

- **Cuota de Play Integrity**: la API Standard tiene **10,000 solicitudes diarias**. Con TTL de 1 h y renovación a la mitad, cada dispositivo activo puede gastar varias solicitudes al día; si la base de usuarios crece, revisar la cuota en Play Console y solicitar un nivel mayor.
- **Token de debug**: es una credencial de desarrollo; si se filtra, revocarlo en **Manage debug tokens**.
- **Firma**: la huella de Play App Signing es distinta de la de subida; si solo se registra una, parte de los usuarios quedará como no verificada. Registrar ambas.
- **iOS/Web/escritorio** quedan sin App Check (no-op silencioso), sin impacto en usuarios.
- **Token de debug en logcat**: en builds debug el SDK imprime el token en logcat por diseño; no tomar capturas de logcat para publicar.

---

## 7. Verificación en este cambio

- `flutter analyze`: 0 incidencias.
- `flutter test test/app_check_service_test.dart`: 11/11 (selección de proveedor por plataforma/modo, éxito, error, timeout, omisión en web/escritorio, sin Firebase inicializado y guardas de código).
- `flutter test` regresión completa: ver `collab/STATE.md` y `collab/LOG.md`.
- `flutter build apk --debug`: compilado sin instalar en ningún dispositivo.

## 8. Referencias oficiales

- App Check (visión general y servicios soportados): <https://firebase.google.com/docs/app-check>
- Play Integrity en Android: <https://firebase.google.com/docs/app-check/android/play-integrity-provider>
- Proveedor debug en Android: <https://firebase.google.com/docs/app-check/android/debug-provider>
- App Attest en iOS: <https://firebase.google.com/docs/app-check/ios/app-attest-provider>
- DeviceCheck en iOS: <https://firebase.google.com/docs/app-check/ios/devicecheck-provider>
- Métricas de solicitudes: <https://firebase.google.com/docs/app-check/monitor-metrics>
- Backend propio (fase futura): <https://firebase.google.com/docs/app-check/custom-resource-backend>
