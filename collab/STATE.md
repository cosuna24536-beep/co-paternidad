# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-05 · AG_

## Snapshot

- Rama `main`, árbol limpio sincronizado con `origin/main`.
- App `1.1.1+51` en producción (Play Console, bundle 51 `completed`). Internal: 49. Alpha: 45.
- Dispositivos de prueba: ver `CLAUDE.md`.
- Config Claude Code: `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=65` (respaldo `settings.json.bak-2026-11-05`).

## Locks

_(ninguno activo — AG liberó apps/api/, apps/mobile-flutter/ y marketing/)_

## Haciendo

- AG: Tareas completadas: 1) Cambio de contraseña en Ajustes (API + UI), 2) Notificación programada de cambio de turno de custodia (semanal domingos 18:00), 3) Actualización de capturas para Play Store en marketing/ y docs/store_assets/.

## Siguiente

- Esperar autorización explícita del usuario antes de compilar AAB o publicar en Play Console.
- Continuar con las siguientes prioridades del proyecto.

## Bloqueado / en espera

_(nada bloqueado)_

## Decisiones

- 2026-11-05 — Implementación de Suite de Seguridad & Ajustes COMPLETADA:
  1. Cambio de contraseña: nuevo endpoint `POST /auth/change-password` en Fastify con validación Zod y bcrypt (cost 12), integrado en `auth_service.dart`, `ChangePasswordDialog` y en Ajustes de la app móvil. Desplegado y verificado en contenedor remoto `coparenting-api`.
  2. Recordatorio semanal de custodia: soporte de agendamiento local en `notification_service.dart` (domingos a las 18:00) y switch persistente en Ajustes.
  3. Capturas de Play Store actualizadas: capturas reales a 1080x2340 en Samsung Galaxy A55 incorporando el Régimen de Custodia activo (`01_screenshot_custodia_home.png`), suite de seguridad y biometría (`06_screenshot_seguridad_completa.png`) y login con recordar correo (`04_screenshot_seguridad_login.png`).
  4. Actualizado script `update_play_store_listing.py` para sincronizar las nuevas capturas. No ejecutado sin confirmación.

- 2026-11-05 — Optimización de Rendimiento & Profiling COMPLETADA: Compresión nativa en ImagePicker (85% calidad, 1920 max) en Gastos y Diario; timer pasivo de fondo espaciado a 60s (reducción del 83% de wake locks/batería); eliminación de memory leaks añadiendo dispose a controllers en IA Chat y Documentos Legales; tokens de diseño aplicados en Calendario.
- 2026-11-05 — Auditoría de Seguridad & PII COMPLETADA: Cero interpolaciones SQL en backend Fastify; redact ampliado en Fastify logger para req.body.password, req.body.idToken, token y cookies; verificado almacenamiento seguro en FlutterSecureStorage con cifrado de hardware. Desplegado y verificado en Ubuntu.

- 2026-11-05 — Release 1.1.1 (51) a Producción COMPLETADO: incluye Régimen de Custodia, erradicación de SafetyNet (Firebase SDKs actualizados), UI/UX sensorial y ergonómica.
- 2026-11-05 — Ficha de Play Store actualizada: eliminación de guiones basura `─────`, eliminación de precios explícitos, descargo oficial incluido, emojis funcionales y notas de versión empáticas.
- 2026-11-05 — UI/UX Polish completado: Feedback háptico, selección animada, barra gráfica interactiva de gastos, accesos rápidos (50/50, 60/40, 70/30) y áreas táctiles ergonómicas en Régimen de Custodia verificadas en Galaxy A55.
- 2026-11-05 — SafetyNet RESUELTO: dependencias Firebase actualizadas (core ^5.1, app_check ^0.5.1, crashlytics ^6.0.1, messaging ^17.0.1); `play-services-safetynet` erradicado del release classpath y verificado en vivo en Galaxy A55.
- 2026-11-05 — URL de Términos: `https://coparentingmx-legal.web.app/legal/terms.html` (200 OK, verificada). `coparentingmx.com` NO existe.
- 2026-11-05 — Campo TOS app en Play Console: `store-settings` NO tiene campo TOS de app. El texto "Condiciones del Servicio" en esa pantalla es el footer de Google, no un campo editable. TOS URL existe y es 200 OK. Riesgo bajo.

## Hecho recientemente

- Compilado AAB v1.1.1+51 y publicado directamente a Producción en Google Play Console (bundle 51, estado completed). Ficha de tienda actualizada.
- Aplicadas mejoras de UI/UX según `/flutter-uiux-polish` en `custody_setup_screen.dart` y `custody_banner.dart` (haptics, animated transitions, split visual, botones ergonómicos). `flutter analyze` 0 issues y probado en Galaxy A55.
- Creadas e integradas 4 skills clave en `.claude/skills/`: `flutter-uiux-polish`, `flutter-performance-profiling`, `security-pii-auditor` y `play-console-devops`.
- Régimen de Custodia E2E probado en Galaxy A55 y desplegado en backend Ubuntu (`codex-servidor`).
- Actualizado Firebase eliminando aviso SafetyNet. `flutter analyze` 0 issues.

