# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-16 · CC (Fase 1 completa y verificada; API prod pendiente de despliegue)

## Snapshot

- Rama `main` actualizada con merge fast-forward de `ux/reglas-ux` (`d1597a5`); pendiente push a `origin/main`.
- Rama `main` sincronizada con `origin/main` (árbol de trabajo limpio).
- **Release v1.2.4 (58) publicado a PRODUCCIÓN en Google Play Console** (Edit ID `09138104642151066519`, SHA1 `e8486e2e70be1f42159b3cbfab8f9e5de1388687`):
  - Incluye la normalización exhaustiva sobre 25 screens y 14 widgets (`799fdeb` — 0 desviaciones en radios `12/16/24/32`, espaciados `4..32` y fuentes `12..44`), fix de pantalla negra en Ficha Médica (`50721a8`) y hotfix API (`d23d2fe`).
  - Mapeo R8 (`proguard.map`) verificado embebido dentro de `app-release.aab` (`BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map`).
  - Tokens centralizados en `AppTheme`: `AppSpacing` (`4..32`), `AppRadius` (`12..32`) y `AppTypography` (Inter + JetBrains Mono).
  - Calidad: 0 issues en `flutter analyze`, 20/20 tests passing en `flutter test`.
- Documentación y repositorio al día: `README.md` actualizado a `v1.2.4 (58)`, `.gitignore` limpiado y script temporal eliminado.
- Galería Google Play Store v1.2.3/v1.2.4: 6 láminas HD activas en tienda (Edit ID `17006254860599530961`).
- APK release `v1.2.4 (58)` instalado y verificado en vivo en Samsung Galaxy A55 (`RZCXB1WK7MR`).

## Fase 1 COMPLETA (commit da9f312, verificada 2026-11-16 en A55)

Las 8 decisiones de Cesar aplicadas y vistas en dispositivo: borrador local, fecha limite/Vencido, Deshacer 5 s, categoria fija (7), comprobante a gasto existente, alertas derivadas (tarjeta "Gasto sin comprobante" en Inicio), onboarding "Comienza gratis" + asistente post-registro omitible con nombre real del hijo/a, calendario sin morado. analyze 0, test 43/43. Capturas: marketing/store-screenshots/f1v_*.png.

## PENDIENTE DE DESPLIEGUE API (produccion NO tiene los cambios)

Verificado: POST .../expenses/:id/evidence responde 404 en https://coparenting-api.caalisolutions.com (health 200). Sin esto, categoria, fecha limite y adjuntar comprobante no persisten en prod. Pasos (requieren autorizacion de Cesar; no se hicieron):
1. Backup de la BD de prod. 2. Aplicar apps/api/src/migrations/022_expense_category_due_date.sql (ADD COLUMN IF NOT EXISTS, segura). 3. Reconstruir y reiniciar contenedor coparenting-api en el homeserver con apps/api de da9f312. 4. Probar: POST evidence debe dar 401 (no 404) y crear un gasto con category/dueDate.

## Locks

- Ninguno.

## Haciendo

- Fase 1 HECHO y verificado (ver arriba). Rama main, sin push. Pendiente solo despliegue API.
- Libre. CC: separado el ícono de perfil (ahora solo personal: foto, tema, PIN, biometría, contraseña, dispositivos de confianza, notificación de custodia, cerrar sesión, eliminar cuenta — nueva `ProfileScreen`) de los ajustes de familia (invitación, split 50/50, registrar hijo, exportes, check-in — se quedan en `SettingsScreen`), con un menú de 3 puntos nuevo en el Dashboard ("Ajustes de Familia" / "Registrar hijo/a"). Verificado EN VIVO en Samsung Galaxy A55 (capturas de pantalla ADB): ambas pantallas quedan correctamente separadas, sin mezcla. `flutter analyze` 0 issues, `flutter test` 20/20 passing. Commit `6e45d62` ya en `origin/main`. Documentación actualizada (`README.md`, `docs/store-readiness-status.md`). **No se compiló AAB ni se tocó Play Console** — próxima versión espera autorización explícita de Cesar.

## Siguiente

- UX-1 HECHO (commit "Mensajes quinto destino"), verificado en A55: 5 destinos caben, toque >=48dp. S22 no conectado.
- UX-2 casi completo: ErrorRetryCard (Reintentar) en Gastos/Calendario/Diario/Mensajes via FamilyService.failedFetches; vacio con CTA en Mensajes (Gastos/Diario/Calendario ya lo tenian); pasos de recibo (Subiendo/Verificando/Guardando) + confirmacion al guardar gasto; haptica y error al enviar mensaje; Hero+visor en fotos del diario; pasos Preparando/Generando en PDF de gastos. Falta: Hero de recibos (se abren como archivo externo, no inline), paso 'Verificando' del PDF, haptica en confirmar custodia (ya existe en custody_banner), calculando 50/50 en liquidacion, verificar en A55.

- Reels v2 aprobados por el usuario (finales); mp4 en `marketing/reels-remotion/out/`.

## Bloqueado / en espera

- Nada bloqueado.

## Decisiones

- 2026-11-14 — Confirmado que `app-release.aab` embebe `proguard.map` automáticamente (API de Play bloquea re-subir `deobfuscationFile` por separado tras commit); actualizado `README.md` y `.gitignore`.
