# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-15 · AG

## Snapshot

- Rama `main` sincronizada con `origin/main` (árbol de trabajo limpio).
- **Release v1.2.4 (58) publicado a PRODUCCIÓN en Google Play Console** (Edit ID `09138104642151066519`, SHA1 `e8486e2e70be1f42159b3cbfab8f9e5de1388687`):
  - Incluye la normalización exhaustiva sobre 25 screens y 14 widgets (`799fdeb` — 0 desviaciones en radios `12/16/24/32`, espaciados `4..32` y fuentes `12..44`), fix de pantalla negra en Ficha Médica (`50721a8`) y hotfix API (`d23d2fe`).
  - Mapeo R8 (`proguard.map`) verificado embebido dentro de `app-release.aab` (`BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map`).
  - Tokens centralizados en `AppTheme`: `AppSpacing` (`4..32`), `AppRadius` (`12..32`) y `AppTypography` (Inter + JetBrains Mono).
  - Calidad: 0 issues en `flutter analyze`, 20/20 tests passing en `flutter test`.
- Documentación y repositorio al día: `README.md` actualizado a `v1.2.4 (58)`, `.gitignore` limpiado y script temporal eliminado.
- Galería Google Play Store v1.2.3/v1.2.4: 6 láminas HD activas en tienda (Edit ID `17006254860599530961`).
- APK release `v1.2.4 (58)` instalado y verificado en vivo en Samsung Galaxy A55 (`RZCXB1WK7MR`).

## Locks

- Ninguno.

## Haciendo

- Libre. Rama `ux/reglas-ux` actualizada con corrección de 3 detalles UI (padding inferior/FAB por encima del dock en Calendario/Gastos y otras vistas vacías, despeje de botón `+` en Salud/Crecimiento sin tapar sello OMS ni historial, y renderizado Markdown en burbujas IA), compilada a APK debug (`229.62 MB`), validada en vivo en Samsung Galaxy A55 (`RZCXB1WK7MR`; `flutter analyze` 0 issues, `flutter test` 20/20 passing) y completadas las 5 capturas `1080x2340` modo oscuro en `marketing/store-screenshots/ux-2026-11-15-v2/` (`00_inicio.png` a `04_expediente.png`, con gasto de ejemplo registrado en `reviewer@coparentingmx.test`); pendiente de revisión/aprobación del usuario para merge a `main`.

## Siguiente

- Reels v2 aprobados por el usuario (finales); mp4 en `marketing/reels-remotion/out/`.

## Bloqueado / en espera

- Nada bloqueado.

## Decisiones

- 2026-11-14 — Confirmado que `app-release.aab` embebe `proguard.map` automáticamente (API de Play bloquea re-subir `deobfuscationFile` por separado tras commit); actualizado `README.md` y `.gitignore`.
