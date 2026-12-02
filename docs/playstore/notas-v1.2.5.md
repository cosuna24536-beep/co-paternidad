# Notas de la versión — CoParenting MX v1.2.5 (59)

## Texto para Google Play (`es-419`, máx. 500 caracteres)

```text
• Mejoras visuales en Inicio, Calendario, Gastos, Mensajes y planes.
• Apariencia simplificada: elige entre tema claro y oscuro.
• Desplazamiento más fluido y estable en Mi Perfil.
• Corrección en balances: los gastos privados ya no afectan los saldos compartidos.
```

Longitud: 255 caracteres.

## Artefactos compilados (2026-12-02)

- **Versión:** `1.2.5+59` (`versionName: 1.2.5`, `versionCode: 59`)
- **AAB release:** `apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab` (`86,756,514` bytes / `82.74 MB`)
  - **SHA-1:** `B49781CC5A6993BFE37A48A1F99F242314F1913F`
  - **SHA-256:** `B00203DB3C07D4F54B5D2086A429B5082E86DC79ABFB0F60385AECED079777B0`
  - **Firma verificada:** Sí, con `jarsigner -verify -verbose -certs` (`jar verified.`, `CN=CoParenting MX, OU=Mobile, O=CA Solutions, L=CDMX, ST=CDMX, C=MX`, `SHA256withRSA`, 2048-bit).
- **APK release:** `apps/mobile-flutter/build/app/outputs/flutter-apk/app-release.apk` (`88,660,077` bytes / `84.55 MB`)
- **Capturas Play Store (`docs/playstore/`):** Pendientes — el Galaxy A55 (`RZCXB1WK7MR`) no respondió por USB ni por Wi-Fi `192.168.1.64:5555`.

## Pendientes explícitamente NO tocados en esta fase

- Declaración de estado de comerciante (Play Console)
- Asociación de dominios web (Play Console)
- Revisión de R8 / borde a borde (edge-to-edge)

## Subida a Google Play Console

- **Vía:** Google Play Developer API (`scripts/upload_to_play_console.py` con cuenta de servicio autorizada)
- **Track:** `production`
- **Edit ID:** `04031597720668701150`
- **Release:** `1.2.5 (59)` · `versionCode: 59` · `status: completed`
- **SHA-1 reportado por Play (`check_play_status.py`):** `b49781cc5a6993bfe37a48a1f99f242314f1913f`
- **Capturas de teléfono (`es-419`):** `phoneScreenshots: 6` actuales en tienda permanecen intactas; las 6 nuevas capturas limpias en claro del build release quedaron pendientes porque el Galaxy A55 (`RZCXB1WK7MR`) no respondió por USB ni por Wi-Fi `192.168.1.64:5555` (el APK release `app-release.apk` de `84.55 MB` ya está compilado para tomarlas en cuanto se conecte).
