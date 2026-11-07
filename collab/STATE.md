# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-07 · AG_

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Fase 1 completada: Intercambio de días de custodia + Check-in opcional de entrega/recepción.
- Base de datos en `codex-servidor`: migración 017 aplicada en `coparenting-postgres`.
- Backend Fastify en `codex-servidor`: `coparenting-api` actualizado con endpoints de swap y check-in, validación Zod, push FCM v1 y healthy.
- App Flutter: widgets y pantallas integrados (`calendar_screen`, `dashboard_screen`, `settings_screen`), `flutter analyze` 0 issues.
- Dispositivo de prueba: Samsung Galaxy A55 (`RZCXB1WK7MR`) disponible.

## Locks

_(ninguno activo — AG liberó apps/api/ y apps/mobile-flutter/)_

## Haciendo

- AG: /goal cumplido al 100%. Fase 1 implementada integralmente y verificada (BD, API, Flutter).

## Siguiente

- Monitorear uso de intercambios de custodia y entregas en entornos de prueba / pre-producción.
- Proceder con siguientes fases según feedback del usuario y coordinación con CC.

## Bloqueado / en espera

_(nada bloqueado)_

## Decisiones

- 2026-11-07 — Fase 1 (Custodia Dinámica & Turnos) COMPLETADA:
  1. Intercambio de Días (*Swap & Reschedule*): migración 017 (`custody_swap_requests`), endpoints Fastify (`POST/GET /custody/swaps`, respond con accept/reject/counter_propose, cancel), expiración automática (24h antes), generación de SHA-256 inmutable al aceptar e inserción automática de evento en calendario, notificaciones push FCM v1.
  2. Registro Opcional de Entrega y Recepción (*Check-in*): migración 017 (`custody_checkins`, columna `custody_checkin_enabled`), endpoints con sellos de tiempo del servidor y confirmación cruzada, switch en Ajustes de Familia.
  3. Componentes Flutter: `RequestSwapDialog` (selector con límite y motivo), `CustodySwapCard` (visualización de estados, contrapropuesta con fecha, aceptar/rechazar/cancelar) y `CustodyCheckinCard` (marca de llegada y botón de confirmación mutua). `flutter analyze` con 0 issues.

## Hecho recientemente

- Migración 017 ejecutada y registrada en base de datos PostgreSQL remota.
- Compilación `tsc` en `apps/api` (0 errores) y contenedor `coparenting-api` reiniciado y verificado en salud.
- Integración en `CalendarScreen` (botón de intercambio + visualización de swaps pendientes).
- Integración en `DashboardScreen` (sección de swaps pendientes + tarjeta de check-in).
- Integración en `SettingsScreen` (toggle de entrega/recepción).
