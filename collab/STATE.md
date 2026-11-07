# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-07 · AG_

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Fases 1, 2, y Opciones A y B completadas.
- Base de datos en `codex-servidor`: migración 018 (`custody_holiday_periods`) activa en `coparenting-postgres`.
- Backend Fastify en `codex-servidor`: `coparenting-api` con endpoints de vacaciones/festivos y mediador BIFF con IA operativo.
- App Flutter: `CustodyHolidaysScreen`, botón "Pulir con IA" en `RequestSwapDialog`, badges y prioridad en `CalendarScreen`, accesos en `SettingsScreen`.
- Pruebas automatizadas: 7 tests pasando en `flutter test`. `flutter analyze` con 0 issues.
- Dispositivo físico: APK compilado e instalado en Samsung Galaxy A55 (`RZCXB1WK7MR`) con verificación en vivo sin desbordamientos de UI.
- Opción C (Release v1.2.0 / Play Console) en espera de aprobación explícita del usuario.

## Locks

_(ninguno activo — AG liberó apps/api/ y apps/mobile-flutter/)_

## Haciendo

- AG: Opciones A y B completadas al 100%. En espera de confirmación para Opción C (Release en Google Play).

## Siguiente

- Opción C: Cuando el usuario lo indique, preparar y compilar AAB v1.2.0 (53) y publicar en Google Play Console.

## Bloqueado / en espera

- Opción C pausada deliberadamente por petición del usuario hasta su autorización explícita.

## Decisiones

- 2026-11-07 — Opción A (Vacaciones y Días Festivos) y Opción B (Mediador BIFF con IA) COMPLETADAS:
  1. Base de datos: migración 018 (`custody_holiday_periods`) con índices por familia y rango de fechas.
  2. Backend: endpoints CRUD de festivos con notificaciones FCM v1 y endpoint `/ai/biff-swap` implementando el estándar BIFF (Bill Eddy) con orquestación Groq + Gemini + fallback algorítmico.
  3. App móvil: `CustodyHolidaysScreen`, prioridad visual de festivos en calendario (bordes ámbar y banner de prioridad), botón "Pulir con IA" en diálogo de swap.
  4. Suite de pruebas: 7 tests automatizados pasando en `flutter test` (0 warnings, 0 errores en `flutter analyze`).
  5. Verificación física: validado visualmente en Samsung Galaxy A55 (`RZCXB1WK7MR`).

## Hecho recientemente

- Creada pantalla `CustodyHolidaysScreen` y agregada a `CalendarScreen` y `SettingsScreen`.
- Integrado asistente BIFF con IA en `RequestSwapDialog` para transformar mensajes en comunicados asertivos y desescalar conflictos.
- Verificación estática limpia: `flutter analyze` 0 issues.
- Verificación dinámica completa: 7/7 pruebas unitarias y de widgets pasadas con `flutter test`.
- Desplegado y verificado en Samsung Galaxy A55.
