# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-05 · AG_

## Snapshot

- Rama `main`, árbol limpio sincronizado con `origin/main`.
- App `1.1.2+52` en PRODUCCIÓN (Play Console, bundle 52 `completed`). Ficha gráfica de tienda actualizada con 6 capturas HD (1080x2340).
- Backend Fastify en `codex-servidor`: migrado a FCM HTTP v1 (`GoogleAuth` con service account), endpoints de seguridad y health check OK.
- Dispositivos de prueba: ver `CLAUDE.md`. Probado y verificado en vivo en Samsung Galaxy A55.

## Locks

_(ninguno activo — AG liberó apps/api/, apps/mobile-flutter/ y marketing/)_

## Haciendo

- AG: /goal cumplido al 100%. Versión 1.1.2 (52) en producción Play Store, ficha gráfica actualizada y backend con FCM v1 operativo.

## Siguiente

- Monitorear adopción de la versión 1.1.2 (52) en Google Play Console.
- Continuar con el roadmap coordinado con CC.

## Bloqueado / en espera

_(nada bloqueado)_

## Decisiones

- 2026-11-05 — Release 1.1.2 (52) a Producción Play Store COMPLETADO:
  1. Suite de Seguridad & Acceso: Biometría (huella/rostro), PIN de 4 dígitos de respaldo, cambio seguro de contraseña (`POST /auth/change-password`) y gestión de dispositivos autorizados con logout remoto.
  2. Migración Backend FCM HTTP v1: eliminada dependencia en la API legacy de FCM; implementado `GoogleAuth` con scope messaging y endpoint v1 `messages:send` usando Bearer tokens automáticos.
  3. Ficha Gráfica Play Store: subidas 6 capturas de alta definición 1080x2340 px, ícono, feature graphic y descripciones optimizadas sin errores.
  4. Rendimiento & Batería: Compresión de imágenes, polling background espaciado a 60s, eliminación de memory leaks en controllers.
  5. Verificación física completa en Samsung Galaxy A55 (`RZCXB1WK7MR`).

## Hecho recientemente

- Compilado AAB v1.1.2+52 y publicado exitosamente a Producción en Google Play Console (`completed`, Edit ID `09927691963578886048`).
- Ejecutado script `update_play_store_listing.py` actualizando ficha gráfica y screenshots en Google Play Console.
- Backend en Docker `codex-servidor` actualizado y verificado con `health` OK.
