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

- [Paso 3] Incrementar versión a `1.1.1+51` en `pubspec.yaml`.
- [Paso 3] Con autorización explícita del usuario: compilar AAB y publicar a Play Console (Internal / Producción).

## Bloqueado / en espera

_(nada bloqueado)_

## Decisiones

- 2026-11-05 — UI/UX Polish completado: Feedback háptico, selección animada, barra gráfica interactiva de gastos, accesos rápidos (50/50, 60/40, 70/30) y áreas táctiles ergonómicas en Régimen de Custodia verificadas en Galaxy A55.
- 2026-11-05 — SafetyNet RESUELTO: dependencias Firebase actualizadas (core ^5.1, app_check ^0.5.1, crashlytics ^6.0.1, messaging ^17.0.1); `play-services-safetynet` erradicado del release classpath y verificado en vivo en Galaxy A55.
- 2026-11-05 — URL de Términos: `https://coparentingmx-legal.web.app/legal/terms.html` (200 OK, verificada). `coparentingmx.com` NO existe.
- 2026-11-05 — Campo TOS app en Play Console: `store-settings` NO tiene campo TOS de app. El texto "Condiciones del Servicio" en esa pantalla es el footer de Google, no un campo editable. TOS URL existe y es 200 OK. Riesgo bajo.

## Hecho recientemente

- Aplicadas mejoras de UI/UX según `/flutter-uiux-polish` en `custody_setup_screen.dart` y `custody_banner.dart` (haptics, animated transitions, split visual, botones ergonómicos). `flutter analyze` 0 issues y probado en Galaxy A55.
- Creadas e integradas 4 skills clave en `.claude/skills/`: `flutter-uiux-polish`, `flutter-performance-profiling`, `security-pii-auditor` y `play-console-devops`.
- Régimen de Custodia E2E probado en Galaxy A55 y desplegado en backend Ubuntu (`codex-servidor`).
- Actualizado Firebase eliminando aviso SafetyNet. `flutter analyze` 0 issues.

