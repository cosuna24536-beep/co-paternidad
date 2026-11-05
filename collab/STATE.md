# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-05 · CC_

## Snapshot

- Rama `main`, árbol limpio. 3 commits locales sin `push` a `origin` (`5ec3f94`, `76c3067`, `0745413`).
- App `1.1.0+50` en producción (Play Console, bundle 50). Internal: 49. Alpha: 45.
- Dispositivos de prueba: ver `CLAUDE.md`.
- Config Claude Code: `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=65` (respaldo `settings.json.bak-2026-11-05`).

## Locks

_(vacío)_

## Haciendo

_(nada activo)_

## Siguiente

- [Paso 2] Actualización preventiva de Firebase (resolver aviso SafetyNet de play-services-safetynet).
- [Paso 3] Preparar versión v1.1.1+51 para Google Play (bump de versión y compilación AAB bajo autorización).

## Bloqueado / en espera

- **Aviso SafetyNet** (`play-services-safetynet:18.0.0`, vía `firebase_app_check 0.3.2+10`): informativo, sin urgencia. Plan: actualizar a `firebase_app_check 0.5.x` junto con `firebase_core`, `firebase_crashlytics` y `firebase_messaging`; probar en S22, A55 y Oppo antes de compilar. No usar exclusión Gradle (el plugin importa clases de SafetyNet → riesgo de crash). Hacerlo junto con la próxima versión funcional.

## Decisiones

- 2026-11-05 — URL de Términos: `https://coparentingmx-legal.web.app/legal/terms.html` (200 OK, verificada). `coparentingmx.com` NO existe.
- 2026-11-05 — Campo TOS app en Play Console: `store-settings` NO tiene campo TOS de app. El texto "Condiciones del Servicio" en esa pantalla es el footer de Google, no un campo editable. TOS URL existe y es 200 OK. Riesgo bajo.
- 2026-11-05 — Opción A (actualizar dependencias Firebase) preferida sobre B (exclusión Gradle) para el aviso SafetyNet.

## Hecho recientemente

- v1.0.24+46 (fix Hero tags / blurRadius), luego 1.0.25 → 1.1.0+50 (monetización, landing, fix teclado Android).

