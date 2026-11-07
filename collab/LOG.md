# Bitácora (solo añadir líneas al final; 1 línea por entrada)

2026-11-05 · AG · Creada carpeta `collab/` (PROTOCOL, STATE, LOG) y `AGENTS.md`; enlazado desde `CLAUDE.md`.
2026-11-05 · AG · `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=65` en `~/.claude/settings.json` (con respaldo).
2026-11-05 · AG · Verificadas URLs legales (terms/privacy/delete-account/support → 200). Investigado aviso SafetyNet.
2026-11-05 · CC · Confirmado: feature custodia 100% completa (migrations 014+015, API 7 rutas, Flutter 3 archivos). Store-settings no tiene campo TOS de app (es footer de Google). Árbol limpio, cambios sin commit son de AG.
2026-11-05 · AG · Verificado flutter analyze (0 issues), typecheck API (0 issues) y actualizado spec.md de custodia a "Done".

2026-11-05 · AG · Desplegado APK debug con feature de Régimen de Custodia en Samsung Galaxy A55 (RZCXB1WK7MR). Onboarding cargado exitosamente.
2026-11-05 · AG · Fix getCustodyCoParents (role in 'payer','coParent'), proxy Caddy configurado, y validado E2E en Samsung Galaxy A55 el flujo completo de Régimen de Custodia y banner en Dashboard.
2026-11-05 · AG · Actualizadas dependencias Firebase (core ^5.1, app_check ^0.5.1, crashlytics ^6.0.1, messaging ^17.0.1); erradicado play-services-safetynet y verificado en Samsung A55.
2026-11-05 · AG · Creadas e integradas 4 skills estratégicas en .claude/skills/: flutter-uiux-polish, flutter-performance-profiling, security-pii-auditor y play-console-devops; registradas en CLAUDE.md.
2026-11-05 · AG · UI/UX polish aplicado en Régimen de Custodia y CustodyBanner (haptics, selección animada, split visual, chips y ergonomía ≥48dp); verificado en vivo en Galaxy A55 y flutter analyze 0 issues.
2026-11-05 · AG · Release v1.1.1 (51) compilado y publicado directamente a PRODUCCIÓN en Google Play Console con notas de versión empáticas; ficha de tienda actualizada cumpliendo directrices estrictas ASO.
2026-11-05 · AG · Aplicadas optimizaciones de rendimiento y seguridad PII: compresión nativa de imágenes (1920/85%) en Gastos/Diario, auto-refresh pasivo a 60s, eliminación de fugas en dispose (IA Chat/Legal), redacción de logs en Fastify y desplegado en Ubuntu. flutter analyze 0 issues.
2026-11-05 · AG · Implementada suite completa de seguridad y autenticación: migración 016, endpoints de dispositivos y retos push en Fastify, biometría local_auth, PIN de 4 dígitos (SHA-256), vista de autorización push out-of-band, pantalla de Dispositivos de Confianza y switch de recordar correo. flutter analyze 0 issues.
2026-11-05 · AG · Completadas 3 mejoras: cambio de contraseña en Ajustes (API POST /auth/change-password + UI modal), recordatorio local de cambio de custodia (domingos 18:00), y capturas reales en A55 para Play Store (01_screenshot_custodia_home, 04_screenshot_seguridad_login, 06_screenshot_seguridad_completa).
2026-11-05 · AG · Release v1.1.2 (52) compilado y publicado a PRODUCCIÓN en Google Play Console (bundle 52 completed); ficha gráfica actualizada (6 capturas HD + textos); backend migrado a FCM HTTP v1 con GoogleAuth y verificado en vivo.
2026-11-05 · AG · Pulidas las 6 capturas de Play Store: removidas barras superior e inferior del SO y reemplazado Reviewer por Carlos; subidas y confirmadas en Play Console.
2026-11-07 · AG · Implementada Fase 1 completa: migración 017 (swaps y checkins), endpoints Fastify con Zod y FCM v1, widgets RequestSwapDialog, CustodySwapCard y CustodyCheckinCard integrados en Calendario y Dashboard, toggle en Ajustes; tsc 0 errores, flutter analyze 0 issues.
2026-11-07 · AG · Implementada Fase 2 completa + 3 opciones: reporte pericial PDF con folios y SHA-256 en PdfReportService, pantalla CustodyHistoryScreen con filtros y exportación, 5 tests automatizados pasando en flutter test, APK instalado y verificado en vivo en Galaxy A55.
2026-11-07 · AG · Implementadas Opción A (Vacaciones/Festivos) y Opción B (Mediador BIFF IA): migración 018 en codex-servidor, endpoints Fastify, CustodyHolidaysScreen, botón Pulir con IA en RequestSwapDialog, 7/7 tests pasando, verificado en Galaxy A55. Opción C reservada.
2026-11-07 · AG · Release v1.2.0 (53) publicado a PRODUCCIÓN en Google Play Console: AAB compilado, ficha actualizada con Feature Graphic 3D mockup dual y 6 capturas HD, y Figma MCP configurado con archivo oficial.
2026-11-07 · AG · Auditoría y Hardening OWASP API Top 10 completado en Fastify: blindaje criptográfico JWT (HS256 estricto), remediadas 2 brechas BOLA/IDOR, rate-limit en Auth/IA, Helmet reforzado, suite de tests de penetración automatizada (6/6 passing) y desplegado en vivo a codex-servidor.
2026-11-07 · AG · Fix mappers en server.ts: safeDateString y safeIsoString aplicados en mapChild, mapMember, mapSubscription, mapCoreRow, mapFamilyFile y dossier; resuelto bug de "Sin fecha" en perfiles de hijos y deserialización segura de entitlements text[]; 7/7 vitest y 7/7 flutter test passing; desplegado en codex-servidor.
2026-11-07 · AG · Corregidos 14 falsos positivos de TypeScript en VS Code: creado tsconfig.json raíz con module NodeNext/target ES2022 y reordenados imports en server.ts; 0 problemas en Problems tab de VS Code, tsc y vitest pasando.
2026-11-07 · AG · Tipado seguro en server.ts:3579 (.map(String) sin casting inseguro) y reubicación de imports dinámicos dentro de beforeAll en security_owasp_audit.test.ts:L9-10; 0 problemas en TypeScript y desplegado en codex-servidor.
