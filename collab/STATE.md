# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-07 · AG_

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Fases 1 y 2 completadas: Swaps, Check-in, Reporte Pericial PDF y Pantalla de Bitácora.
- Base de datos en `codex-servidor`: migración 017 activa en `coparenting-postgres`.
- Backend Fastify en `codex-servidor`: `coparenting-api` con FCM v1, Zod y endpoints de turnos operativos.
- App Flutter: `CustodyHistoryScreen`, `RequestSwapDialog`, `CustodySwapCard`, `CustodyCheckinCard`, `PdfReportService`.
- Pruebas automatizadas: 5 tests pasando en `flutter test`. `flutter analyze` con 0 issues.
- Dispositivo físico: APK compilado e instalado en Samsung Galaxy A55 (`RZCXB1WK7MR`) con verificación en vivo.

## Locks

_(ninguno activo — AG liberó apps/api/ y apps/mobile-flutter/)_

## Haciendo

- AG: /goal cumplido al 100%. Fase 1 y Fase 2 implementadas, probadas en emulador/físico y testeadas.

## Siguiente

- Monitorear experiencia en el Galaxy A55 y retroalimentación de usuario.
- Diseñar y abordar Fase 3 según hoja de ruta acordada con CC.

## Bloqueado / en espera

_(nada bloqueado)_

## Decisiones

- 2026-11-07 — Fase 2 (Reporte Pericial & Bitácora de Custodia) COMPLETADA:
  1. Generador Pericial de Reporte en PDF (`PdfReportService`): documento legal con formato pericial, folios oficiales (`CPMX-CUST-...`), tablas de swaps con hashes criptográficos SHA-256 de acuerdos, bitácora de puntualidad de entregas y certificación para procesos judiciales.
  2. Pantalla de Bitácora e Historial (`CustodyHistoryScreen`): pestañas para intercambios y entregas, filtros por chip (Aceptados, Pendientes, Rechazados), copia de hash SHA-256 al portapapeles y botón de exportar reporte PDF.
  3. Integraciones de Acceso: botón dedicado en `CalendarScreen` (AppBar) y tarjeta en `SettingsScreen` (Reportes y Documentación de Apoyo).
  4. Suite de Tests: 5 pruebas automatizadas pasando (`custody_widgets_test.dart`, `custody_pdf_report_test.dart`, `widget_test.dart`).

## Hecho recientemente

- Implementada pantalla `CustodyHistoryScreen` con filtrado dinámico y vista de firmas SHA-256.
- Implementado generador `generateAndShareCustodyReport` y `previewCustodyReport` en `PdfReportService`.
- Verificación estática limpia: `flutter analyze` 0 issues.
- Verificación dinámica completa: 5/5 pruebas unitarias y de widgets pasadas con `flutter test`.
- APK debug compilado e instalado con éxito en Samsung Galaxy A55 vía ADB; validado visualmente en pantalla.
