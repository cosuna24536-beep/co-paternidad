# CoParenting MX Constitution

## Core Principles

### I. Seguridad No Negociable

La seguridad del usuario y la integridad de los datos son prioritarias sobre velocidad de entrega.

- Los JWT DEBEN validarse con `jsonwebtoken.verify()`, nunca con `jwt.decode()`.
- Los webhooks de RevenueCat DEBEN validar el header `X-RevenueCat-Webhook-Auth` antes de procesar.
- Todas las queries SQL DEBEN usar parámetros (`$1`, `$2`); la interpolación de strings está prohibida.
- Los tokens DEBEN almacenarse en `flutter_secure_storage`, nunca en `SharedPreferences` ni variables en memoria no protegida.
- Los archivos `.env`, `google-services.json`, `GoogleService-Info.plist` y `keystore.jks` NUNCA deben editarse ni commitearse sin autorización explícita del usuario.

**Rationale:** CoParenting MX maneja datos sensibles de familias (menores, acuerdos legales, gastos).
Una brecha de seguridad tendría consecuencias legales y de confianza irreversibles.

### II. Control de Publicación

Ningún artefacto llega a producción sin autorización explícita del usuario en el chat.

- NUNCA ejecutar `flutter build appbundle` ni subir a Play Console sin confirmación previa.
- NUNCA ejecutar `upload_to_play_console.py` ni `promote_to_production.py` de forma autónoma.
- Para builds locales de prueba usar `/deploy-local`; para producción, esperar la orden explícita.

**Rationale:** El usuario requiere control total sobre el ciclo de release para coordinar con
soporte, marketing y QA antes de cada publicación.

### III. Consistencia de Stack

El stack técnico está fijado y no debe reemplazarse sin decisión explícita del usuario.

- **App móvil**: Flutter 3.12 · Dart SDK ^3.12.0
- **Backend**: Fastify 5 · TypeScript 6 · Node.js
- **Base de datos**: PostgreSQL con cliente `pg`
- **Auth**: Google Sign-In + JWT (`jsonwebtoken`)
- **Push/Crashes**: Firebase (Messaging, Crashlytics)
- **Monetización**: RevenueCat (`purchases_flutter` v9)
- No proponer alternativas a las librerías establecidas sin que el usuario lo solicite.

**Rationale:** El proyecto está en producción. Cambios de stack implican migraciones costosas
y riesgo de regresiones para usuarios activos.

### IV. Convenciones de Código

El código DEBE seguir las convenciones del proyecto para mantener coherencia y facilitar revisiones.

**Flutter:**
- Leer `lib/theme/` antes de cualquier cambio de UI; nunca hardcodear colores hex ni strings de UI.
- Nuevas pantallas DEBEN crearse con el skill `/flutter-screen`.
- Los services DEBEN usar `async/await` con `try/catch` para todos los errores HTTP.

**API (Fastify/TypeScript):**
- Todos los endpoints DEBEN validar entrada con Zod.
- El middleware de auth DEBE ejecutarse antes del handler.
- Nuevas migraciones van en `apps/api/src/migrations/` con nombre con timestamp.

**Rationale:** Convenciones explícitas reducen el tiempo de revisión y previenen errores
comunes de seguridad (inyección, tokens en texto plano).

### V. Calidad Antes de Velocidad

El código DEBE pasar validaciones automáticas antes de considerarse completo.

- El TypeScript de la API DEBE compilar sin errores (`npm run typecheck`) tras cada edición de `.ts`.
- El análisis estático de Flutter (`flutter analyze`) DEBE pasar en 0 warnings antes de deploy.
- El agente `security-reviewer` DEBE invocarse al modificar auth, JWT, webhooks o queries SQL.

**Rationale:** Los hooks de CI automáticos (`PostToolUse`) ya ejecutan `typecheck`; este principio
alinea el proceso de desarrollo con esa garantía técnica.

### VI. Simplicidad e Intención

Implementar exactamente lo que se pidió; no añadir funcionalidad no solicitada.

- No agregar features, refactors ni abstracciones más allá de lo que la tarea requiere.
- No diseñar para requisitos futuros hipotéticos (YAGNI).
- No agregar manejo de errores para escenarios imposibles; confiar en las garantías del framework.
- Comentarios solo cuando el "por qué" no es obvio; nunca comentar el "qué".

**Rationale:** La complejidad acumulada no pedida es la mayor fuente de deuda técnica en este proyecto.

## Seguridad y Cumplimiento

- Validar toda entrada de usuario en la frontera del sistema (endpoints API con Zod).
- No exponer stack traces ni mensajes de error internos al cliente móvil.
- Los logs de Firebase Crashlytics NO DEBEN incluir PII (nombres, correos, datos de menores).
- Las migraciones de base de datos DEBEN ser reversibles o tener plan de rollback documentado.
- Revisión de seguridad obligatoria (`security-reviewer`) para cualquier cambio en:
  `apps/api/src/routes/auth*`, `apps/api/src/routes/webhooks*`, y queries SQL nuevas.

## Flujo de Desarrollo

1. **Feature nueva** → `/speckit-specify` → `/speckit-plan` → `/speckit-tasks` → `/speckit-implement` → `/speckit-converge`
2. **Bug** → `specify extension add bug` → `/speckit-bug-assess` → `/speckit-bug-fix` → `/speckit-bug-test`
3. **Pantalla Flutter nueva** → `/flutter-screen`
4. **Deploy local prueba** → `/deploy-local` (instala en S22 `R5CTA0VZZ8B` y A55 `RZCXB1WK7MR`)
5. **Deploy producción** → autorización explícita del usuario → build AAB → Play Console

Los artefactos de spec viven en `.specify/features/<slug>/`. Cada feature DEBE tener `spec.md`,
`plan.md` y `tasks.md` antes de comenzar implementación.

## Governance

Esta constitución es el documento rector del proyecto CoParenting MX. Tiene precedencia sobre
cualquier convención implícita, decisión verbal o práctica ad-hoc.

**Enmiendas:**
- Cualquier cambio DEBE ser solicitado explícitamente por el usuario en el chat.
- Los cambios de principios existentes requieren bump MAJOR o MINOR según impacto.
- Las clarificaciones y correcciones tipográficas son bump PATCH.
- El campo `Last Amended` DEBE actualizarse en cada enmienda.

**Versionado:** `MAJOR.MINOR.PATCH` — semántica según impacto en gobernanza.

**Revisión de cumplimiento:** Los hooks de `.claude/settings.json` (PreToolUse/PostToolUse)
refuerzan automáticamente los principios I y V. El principio II se revisa en cada sesión
antes de cualquier build.

**Version**: 1.0.0 | **Ratified**: 2026-11-03 | **Last Amended**: 2026-11-03
