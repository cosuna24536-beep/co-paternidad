# Notas de la versión — CoParenting MX v1.2.7 (61)

## Texto para Google Play (`es-419`, máx. 500 caracteres)

```text
• Corrección de la visualización a pantalla completa (borde a borde) en todos los dispositivos: la app ahora se muestra correctamente hasta los bordes de la pantalla, sin barras que tapen el contenido.
```

Longitud: 204 caracteres.

## Artefactos compilados (2026-12-02)

- **Versión:** `1.2.7+61` (`versionName: 1.2.7`, `versionCode: 61`)
- **AAB release:** `apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab` (`87,262,286` bytes / `83.22 MB`)
  - **SHA-1:** `B3F4012FE1BDA042C31844EDD1D791741BAD9680`
  - **Firma verificada:** Sí (Fase 10, commit `db8797b`).

## Subida a Google Play Console

- **Vía:** Google Play Developer API (`scripts/upload_to_play_console.py` con cuenta de servicio autorizada)
- **Track:** `production`
- **Fase 10:** corrige la causa real del aviso de borde a borde (orden de `enableEdgeToEdge()`, estilos v30, visores con `AppTheme.systemOverlayStyle`).
