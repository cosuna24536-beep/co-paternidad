# Integración gratuita de Firebase en CoParenting MX

Documento de referencia para los tres servicios gratuitos de Firebase integrados en `apps/mobile-flutter` (`com.coparentingmx.app`):

1. **Firebase Remote Config** (`firebase_remote_config: ^7.1.0`)
2. **Firebase Performance Monitoring** (`firebase_performance: ^0.12.2`)
3. **Firebase In-App Messaging** (`firebase_in_app_messaging: ^0.10.2`)

Todos comparten el mismo patrón no bloqueante y tolerante a fallos definido en [`main.dart`](../../apps/mobile-flutter/lib/main.dart) y [`analytics_service.dart`](../../apps/mobile-flutter/lib/services/analytics_service.dart): si Firebase no está disponible o un fetch tarda más de lo esperado, la aplicación arranca sin interrupciones usando valores por defecto seguros.

---

## 1. Plugins agregados y compatibilidad

| Producto | Paquete Flutter | Versión en `pubspec.yaml` | Compatibilidad verificada |
| :--- | :--- | :--- | :--- |
| Remote Config | `firebase_remote_config` | `^7.1.0` | Compatible con `firebase_core ^5.1.0` (`5.1.0` resuelto) |
| Performance Monitoring | `firebase_performance` | `^0.12.2` | Compatible con `firebase_core ^5.1.0` (`5.1.0` resuelto) |
| In-App Messaging | `firebase_in_app_messaging` | `^0.10.2` | Compatible con `firebase_core ^5.1.0` (`5.1.0` resuelto) |

> **Nota Android / R8 / AGP 9.0.1:** No se añadió el plugin Gradle adicional de `firebase-perf` para preservar la configuración actual de R8 (`isOptimizationsEnabled`), edge-to-edge y compatibilidad con AGP 9.0.1. La recolección automática del SDK (`app_start`, render de pantallas y traza manual) opera directamente mediante `firebase_performance`.

---

## 2. Arquitectura en código

- [`remote_config_service.dart`](../../apps/mobile-flutter/lib/services/remote_config_service.dart): `RemoteConfigService` (`ChangeNotifier`) carga valores por defecto locales, aplica `fetchTimeout` corto (`5 s`) y `minimumFetchInterval` (`1 min` en debug, `1 h` en release), y ejecuta `fetchAndActivate()` en segundo plano sin bloquear el arranque.
- [`maintenance_banner.dart`](../../apps/mobile-flutter/lib/widgets/maintenance_banner.dart): `MaintenanceBanner` muestra un aviso en **Inicio** únicamente cuando `maintenance_mode == true`, reutilizando los tokens del tema (`AppTheme.amberSoftLight/Dark`, `AppTheme.amberLight/Dark`, `AppTypography`, `AppRadius.br16`, iconos Phosphor). Cuando es `false` no renderiza nada visible.
- [`performance_service.dart`](../../apps/mobile-flutter/lib/services/performance_service.dart): `PerformanceService` habilita la recolección automática (`setPerformanceCollectionEnabled(true)`) y expone `startTrace` / `stopTrace` tolerantes a fallos. En [`dashboard_screen.dart`](../../apps/mobile-flutter/lib/screens/dashboard_screen.dart) registra **una sola traza manual** llamada `home_initial_load` durante la primera carga de Inicio.
- [`in_app_messaging_service.dart`](../../apps/mobile-flutter/lib/services/in_app_messaging_service.dart): `InAppMessagingService` habilita la entrega de campañas (`setAutomaticDataCollectionEnabled(true)` y `setMessagesSuppressed(false)`). Sin campañas activas en Firebase Console no muestra ningún diálogo ni mensaje de prueba.
- [`main.dart`](../../apps/mobile-flutter/lib/main.dart): `initFirebaseFreeServices()` inicializa los tres servicios en paralelo tras `Firebase.initializeApp()` usando `unawaited(...)`, y `activateAppCheck()` ([`app_check_service.dart`](../../apps/mobile-flutter/lib/services/app_check_service.dart)) activa Firebase App Check en modo monitoreo, sin bloquear el arranque si falla o expira. Proveedores y registro en consola: [`docs/firebase-app-check.md`](../firebase-app-check.md).

---

## 3. Parámetros de Remote Config y valores por defecto

| Clave | Tipo | Valor por defecto en app | Comportamiento cuando cambia |
| :--- | :--- | :--- | :--- |
| `maintenance_mode` | `boolean` | `false` | `false`: no muestra nada en Inicio. `true`: muestra `MaintenanceBanner` en la parte superior de Inicio (sin bloquear el uso de la app). |
| `maintenance_message` | `string` | `""` (vacío) | Texto del banner cuando `maintenance_mode` es `true`. Si está vacío, la app muestra un texto breve por defecto en español. |

> No existen parámetros de versión mínima obligatoria ni bloqueos forzosos de acceso.

---

## 4. Cómo usar cada producto desde Firebase Console

*(Esta fase deja la integración lista en código; los valores remotos y la primera campaña se publican después desde Firebase Console.)*

### A. Remote Config (aviso de mantenimiento)
1. En **Firebase Console**, abre el proyecto de **CoParenting MX**.
2. En el menú lateral izquierdo, entra en **Run** (o **Engage / Participación**) → **Remote Config**.
3. Si aún no existen los parámetros, crea ambos con **Add parameter** / **Agregar parámetro**:
   - `maintenance_mode` (tipo **Boolean**, valor inicial `false`).
   - `maintenance_message` (tipo **String**, valor inicial vacío o tu texto de aviso).
4. Cuando necesites mostrar un aviso en Inicio, edita `maintenance_mode` a `true`, escribe el texto en `maintenance_message` y presiona **Publish changes** / **Publicar cambios**.
5. Para ocultar el banner al terminar el mantenimiento, cambia `maintenance_mode` a `false` y vuelve a **Publicar cambios**.

### B. In-App Messaging (avisos dentro de la app)
1. En **Firebase Console**, ve al menú lateral → **Messaging** (o **Engage / Participación**) → **In-App Messaging**.
2. Haz clic en **Create your first campaign** / **Crear campaña**.
3. Elige estilo (**Banner**, **Modal**, **Card** o **Image only**), título, cuerpo y botón opcional, cuidando textos breves en español.
4. En **Target** (Orientación), selecciona la app Android `com.coparentingmx.app` (y opcionalmente versión o audiencia).
5. En **Scheduling** (Programación), define fecha de inicio/fin y el evento disparador (por ejemplo `app_launch` o `on_foreground`).
6. Antes de publicar, puedes usar **Test on device** ingresando el **Firebase Installation ID (FID)** del dispositivo de pruebas. Cuando esté listo, presiona **Publish** / **Publicar**.

### C. Performance Monitoring (rendimiento en producción)
1. En **Firebase Console**, ve al menú lateral → **Release & Monitor** (o **Calidad / Quality**) → **Performance**.
2. En el tablero **Dashboard** podrás consultar:
   - **App start time**: tiempo de arranque en frío/caliente.
   - **Screen rendering** (*Slow rendering* y *Frozen frames*): fluidez por pantalla.
   - **Custom traces** → `home_initial_load`: duración de la carga inicial de datos en Inicio (consultas paralelas iniciales de familia, calendario, gastos, tareas y expediente).
3. Nota: las métricas de Performance aparecen en consola después de recopilar sesiones reales o de prueba con conexión a internet (pueden tardar algunas horas en consolidarse).

---

## 5. Pendiente para realizar después en Firebase Console
- Crear y publicar los parámetros iniciales `maintenance_mode` (`false`) y `maintenance_message` (`""`) en **Remote Config**.
- Crear y probar la primera campaña en **In-App Messaging** cuando se requiera comunicar una novedad dentro de la app.
- Verificar la llegada de métricas automáticas y de la traza `home_initial_load` en **Performance Monitoring** tras usar la app con red.
