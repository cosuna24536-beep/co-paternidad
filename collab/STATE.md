# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-07 · AG_

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Fases 1, 2, Opciones A, B y C COMPLETADAS AL 100%.
- Base de datos en `codex-servidor`: migración 018 (`custody_holiday_periods`) activa en `coparenting-postgres`.
- Backend Fastify en `codex-servidor`: `coparenting-api` desplegado con vacaciones/festivos y mediador BIFF con IA.
- App Flutter: v1.2.0 (53) compilada en release y publicada en Google Play Console.
- Ficha de tienda Google Play: Feature Graphic 1024x500 con mockup 3D dual y 6 capturas HD (1080x2340) actualizadas y confirmadas.
- Figma: Archivo "CoParenting MX - Mockups Oficiales" creado con frames de todas las pantallas y mockup 3D.
- Producción Play Store: Track `production` activo en versión 1.2.0 (53) con status `completed`.

## Locks

_(ninguno activo — AG liberó apps/api/ y apps/mobile-flutter/)_

## Haciendo

- AG: Release 1.2.0 (53) publicado a Producción en Google Play Console con éxito total.

## Siguiente

- Monitorear aprobación y distribución de la actualización en Google Play Store.

## Bloqueado / en espera

_(nada bloqueado)_

## Decisiones

- 2026-11-07 — Release v1.2.0 (Build 53) PUBLICADO DIRECTO A PRODUCCIÓN en Google Play Console:
  1. Compilado Android App Bundle (`app-release.aab` 72.5MB) con flutter analyze 0 issues y 7/7 tests pasando.
  2. Subido y comiteado con éxito en track `production` de Google Play Console (Bundle 53 SHA1: `ea905666...`).
  3. Ficha gráfica actualizada: Feature Graphic 1024x500 con el nuevo mockup 3D dual y 6 capturas de pantalla de 1080x2340.
  4. Figma MCP integrado: cuenta autenticada y archivo oficial de diseño creado y estructurado.

## Hecho recientemente

- Creado y subido Feature Graphic 1024x500 con mockup 3D en perspectiva a Play Store.
- Actualizadas las 6 capturas de pantalla de la ficha de Google Play Store en resolución 1080x2340.
- Incrementada versión a `1.2.0+53` en `pubspec.yaml` y compilado AAB release.
- Publicada la versión 1.2.0 (53) en Producción con notas de versión detalladas sobre Vacaciones/Festivos, Mediador BIFF y Reportes PDF.
