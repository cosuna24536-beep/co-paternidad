# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-10 · AG

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Release 1.2.1 (54) (`versionCode: 54`) publicado en producción en Google Play Console.
- Implementado y verificado en vivo en **Oppo A38** y **Samsung Galaxy A55**:
  1. **Punto 2 (Invitación Bilateral Doble Modalidad):** Deep Links nativos (`https://coparentingmx.caalisolutions.com/join?code=...` y `coparentingmx://join`), autollenado instantáneo en `FamilySetupScreen`, botón de pegar del portapapeles y mensaje enriquecido (enlace directo + código manual). Normalización a minúsculas en auth.
  2. **Punto 3 (Interoperabilidad de Agenda):** `CalendarExportService` (RFC 5545 .ics), `CalendarExportBottomSheet` y detección de cambios ('Actualizar en mi teléfono') en `calendar_screen.dart`.
  3. **Punto 4 (Métricas y Telemetría de Embudos):** Eventos Firebase Analytics cableados en los hitos clave: exportación y actualización de calendario, intercambios de custodia (solicitud y aceptación), expediente legal SHA-256 en PDF, invitaciones compartidas (WhatsApp, enlace directo y código), vinculación de familias y recepción de Deep Links.
- Provisión y autenticación validada 200 OK en producción de `google.reviewer@coparenting.mx` (`REDACTED!`).
- Suite automatizada: 17/17 tests pasando en verde, 0 issues en `flutter analyze`, APK debug instalado y sincronizado en Oppo A38 y Galaxy A55.
- Desplegada landing `/join` y App Links oficiales (`.well-known/assetlinks.json`) en Cloudflare Pages (`coparentingmx.caalisolutions.com`).
- Backend actualizado: soporte para contraseñas de reviewer (`REDACTED!` y `REDACTED`) activo en Fastify.

## Locks

- Ninguno activo

## Haciendo

- Inactivo / esperando instrucciones

## Siguiente

- Punto 1 (Marketing & Reels Remotion v2): Revisión de los 6 reels renderizados por CC cuando el usuario lo solicite.

## Bloqueado / en espera

- Nada bloqueado

## Decisiones

- 2026-11-10 — Doble modalidad de invitación: enlace directo con auto-fill en 1 toque + código manual alfanumérico visible de 48h con botón de pegar portapapeles.
- 2026-11-10 — Calendario Android: extracción limpia de snapshots `.ics` con detección inteligente de cambios pendientes.
