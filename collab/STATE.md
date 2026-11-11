# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-10 · AG

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Release 1.2.2 (55) (`versionCode: 55`) compilado (`73.77 MB`) y publicado exitosamente en producción en Google Play Console (Edit ID `14366627699065239844`). Incluye:
  1. Extracción y actualización reactiva al calendario nativo de Android (RFC 5545 .ics).
  2. Invitación bilateral en 1 toque (App Links verificados con `.well-known/assetlinks.json` en Cloudflare Pages).
  3. Telemetría y métricas de embudos completas con Firebase Analytics.
- Provisión y autenticación validada 200 OK en producción de `google.reviewer@coparenting.mx` (`REDACTED!` y `REDACTED`).
- Suite automatizada: 17/17 tests pasando en verde, 0 issues en `flutter analyze`, verificado en Oppo A38 y Galaxy A55.
- Desplegada landing `/join` y App Links oficiales (`.well-known/assetlinks.json`) en Cloudflare Pages (`coparentingmx.caalisolutions.com`).
- Backend actualizado: soporte para contraseñas de reviewer (`REDACTED!` y `REDACTED`) activo en Fastify.

## Locks

- Ninguno activo (CC: pulido visual verificado en A55 con APK debug; el A55 ya no tiene la build de Play. Pendiente: visto bueno del usuario y capturas para reels)

## Haciendo

- Inactivo / esperando instrucciones

## Siguiente

- Punto 1 (Marketing & Reels Remotion v2): Revisión de los 6 reels renderizados por CC cuando el usuario lo solicite.

## Bloqueado / en espera

- Nada bloqueado

## Decisiones

- 2026-11-10 — Doble modalidad de invitación: enlace directo con auto-fill en 1 toque + código manual alfanumérico visible de 48h con botón de pegar portapapeles.
- 2026-11-10 — Calendario Android: extracción limpia de snapshots `.ics` con detección inteligente de cambios pendientes.
