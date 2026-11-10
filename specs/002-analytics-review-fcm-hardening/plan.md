# Plan de Implementación: v1.2.1 (54) — Analítica, Reseñas Inteligentes y Hardening FCM

**Estado:** Aprobado para Planificación  
**Versión Objetivo:** `1.2.1+54`  
**Áreas:** `apps/mobile-flutter` y `apps/api`

---

## 1. Resumen Ejecutivo y Objetivos

Para desbloquear la inversión en pauta de marketing (meta de 10+ reseñas y medición de costo por adquisición) y maximizar la confiabilidad en producción, este plan aborda 3 pilares técnicos:

1. **Atribución y Embudos (`firebase_analytics`):** Medición de eventos clave desde instalación hasta retención.
2. **Motor de Reseñas Inteligentes (`PlayServices` + `InAppReview`):** Disparo condicional tras momentos de alta satisfacción con enfriamiento (cooldown) y conteo de hitos vía `shared_preferences`.
3. **Hardening de Notificaciones Push FCM (Backend Fastify):** Eliminación de API Legacy obsoleta, validación estricta de códigos HTTP y autolimpieza de tokens desinstalados (`UNREGISTERED`).

---

## 2. Especificación Técnica por Componente

### Componente A: `firebase_analytics` (Cliente Flutter)

#### A.1 Dependencias
* Agregar en `apps/mobile-flutter/pubspec.yaml`:
  ```yaml
  dependencies:
    firebase_analytics: ^11.4.0
  ```

#### A.2 Servicio Centralizado `analytics_service.dart`
* Crear `apps/mobile-flutter/lib/services/analytics_service.dart`:
  * Singleton `analyticsService`.
  * Instancia `FirebaseAnalytics.instance`.
  * Observer de navegación opcional: `FirebaseAnalyticsObserver(analytics: ...)`.
* **Eventos Estándar y Personalizados:**
  * `logAppOpen()`
  * `logSignUp(method)`
  * `logLogin(method)`
  * `logFamilyCreated()`
  * `logChildAdded()`
  * `logExpenseCreated(amount)`
  * `logExpenseSettled(amount)`
  * `logCustodyCheckin(onTime)`
  * `logCustodySwapRequested()`
  * `logCustodySwapAccepted()`
  * `logPdfExported(reportType)`
  * `logBiffAiPolished()`
  * `logInAppReviewRequested(trigger)`

---

### Componente B: Reseñas In-App Inteligentes (`PlayServices` Refactor)

#### B.1 Problema Actual
`playServices.requestReviewIfAppropriate()` solo se dispara en `family_setup_screen.dart` (creación inicial de familia, antes de que el usuario perciba valor) y no tiene control de frecuencia.

#### B.2 Estrategia de Disparo Condicional
1. **Contador de hitos de satisfacción:** Requiere al menos **2 eventos de valor completados** antes de solicitar reseña por primera vez.
2. **Ventana de enfriamiento (Cooldown):** Mínimo **45 días** entre solicitudes consecutivas (para respetar las cuotas de Google Play).
3. **Puntos de Disparo de Alto Valor:**
   * **Hito 1:** Al completar exitosamente un *check-in* de entrega/recogida puntual (`CustodyCheckinCard`).
   * **Hito 2:** Al exportar y compartir la bitácora pericial PDF sellada con SHA-256 (`CustodyHistoryScreen`).
   * **Hito 3:** Al aceptar un acuerdo o swap de custodia (`CustodySwapCard`).
   * **Hito 4:** Al liquidar un gasto compartido 50/50.

#### B.3 Modificaciones en Código
* Actualizar `apps/mobile-flutter/lib/services/play_services.dart`:
  * Integrar `SharedPreferences` para almacenar:
    * `key_review_milestones_count` (int)
    * `key_last_review_requested_timestamp` (int ms)
    * `key_review_already_submitted` (bool)
  * Método: `recordMilestoneAndRequestReview(String triggerName)`

---

### Componente C: Hardening de FCM en Backend (`apps/api/src/server.ts`)

#### C.1 Problema Actual
1. `fetch('https://fcm.googleapis.com/v1/projects/.../messages:send')` no evalúa `if (!response.ok)`. Si Google rechaza un push por token revocado o payload inválido, el error se pierde silenciosamente.
2. Existe un fallback residual hacia `https://fcm.googleapis.com/fcm/send` (API Legacy FCM dada de baja en junio de 2024).

#### C.2 Solución
1. **Eliminar bloque Legacy:** Retirar todas las referencias a `https://fcm.googleapis.com/fcm/send` y `env.FIREBASE_SERVER_KEY`.
2. **Evaluación de Respuestas HTTP v1:**
   ```typescript
   const res = await fetch(`https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`, { ... });
   if (!res.ok) {
     const errorBody = await res.json().catch(() => ({}));
     // Si el token ya no existe (app desinstalada), limpiar en BD
     if (res.status === 404 || errorBody?.error?.details?.some((d: any) => d.errorCode === 'UNREGISTERED')) {
       await pool.query('update users set fcm_token = null where fcm_token = $1', [fcmToken]);
       await pool.query('update user_devices set fcm_token = null where fcm_token = $1', [fcmToken]);
     }
     console.error('[fcm-v1] Error en push:', res.status, errorBody);
   }
   ```

---

## 3. Plan de Tareas Secuencial

| Fase | Tarea | Archivos Afectados | Responsable Sugerido |
| :--- | :--- | :--- | :--- |
| **Fase 1** | Hardening de FCM v1 y autolimpieza en API | `apps/api/src/server.ts` | AG / CC |
| **Fase 2** | Añadir `firebase_analytics` y crear `analytics_service.dart` | `apps/mobile-flutter/pubspec.yaml`, `lib/services/analytics_service.dart`, `lib/main.dart` | CC |
| **Fase 3** | Refactorizar `PlayServices` con lógica de hitos y cooldown | `apps/mobile-flutter/lib/services/play_services.dart` | CC |
| **Fase 4** | Conectar eventos de analítica y disparadores de reseña en pantallas clave | `lib/screens/custody/custody_history_screen.dart`, `lib/widgets/custody_checkin_card.dart`, `lib/widgets/custody_swap_card.dart` | CC |
| **Fase 5** | Incremento de versión `1.2.1+54` y verificación estricta (`flutter analyze`, `tsc`, `vitest`) | `pubspec.yaml`, `apps/api/package.json` | AG |

---

## 4. Criterios de Aceptación (Definición de Terminado)

1. `npm --prefix apps/api run typecheck` y tests de backend pasando al 100%.
2. `flutter analyze` arroja 0 errores y 0 advertencias en modo estricto.
3. Eventos de analítica recibidos en consola de Firebase DebugView (`adb shell setprop debug.firebase.analytics.app com.coparentingmx.app`).
4. `PlayServices` solicita la reseña in-app únicamente tras alcanzar 2 hitos y respeta el cooldown de 45 días.
5. Push notifications a tokens revocados limpian la base de datos sin errores no controlados.
