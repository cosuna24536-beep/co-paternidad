# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-14 · AG

## Snapshot

- Rama `main` sincronizada con `origin/main`.
- **Release v1.2.4 (58) publicado a PRODUCCIÓN en Google Play Console** (Edit ID `09138104642151066519`, SHA1 `e8486e2e70be1f42159b3cbfab8f9e5de1388687`):
  - Incluye la normalización exhaustiva sobre 25 screens y 14 widgets (`799fdeb` — 0 desviaciones en radios `12/16/24/32`, espaciados `4..32` y fuentes `12..44`), el fix de pantalla negra en Ficha Médica (`50721a8`), el hotfix de API (`d23d2fe`) y la remediación UI/UX de `app-design` (`c3368c8`).
  - Tokens centralizados en `AppTheme`: `AppSpacing` (`4, 8, 12, 16, 24, 32`), `AppRadius` (`12, 16, 24, 32`) y `AppTypography` (Inter + JetBrains Mono).
  - Calidad: 0 issues en `flutter analyze`, 20/20 tests passing en `flutter test`.
- Galería Google Play Store v1.2.3/v1.2.4: 6 láminas HD con tipografía calibrada, respiro superior de 140px y status bar 9:41 nórdica activas en tienda (Edit ID `17006254860599530961`).

## Locks

- Ninguno.

## Haciendo

- Libre para nuevas tareas.

## Siguiente

- Reels v2 aprobados por el usuario (finales); mp4 en `marketing/reels-remotion/out/`.

## Bloqueado / en espera

- Nada bloqueado.

## Decisiones

- 2026-11-14 — Publicada versión `1.2.4 (58)` en el track `production` de Google Play Console con normalización completa de las 20 reglas de `app-design` (`799fdeb`).
