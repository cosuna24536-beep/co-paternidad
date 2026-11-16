# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-16 · CC (Fase 1 parcial; 5 preguntas para Cesar abajo)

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

## PREGUNTAS PARA CESAR (Fase 1, bloqueadas; CC detenido en estos puntos)

1. Vencido/Borrador (punto 1): el backend solo tiene status pending/settled; no hay fecha de vencimiento ni borradores. Hecho: chips Pagado/Pendiente. Opciones: (a) dejarlo asi, (b) agregar columnas en API (logica nueva).
2. Deshacer (punto 2): no existe endpoint para eliminar gastos. Para "Deshacer al registrar" hay que (a) crear DELETE /expenses/:id en API, o (b) retrasar 5 s el guardado en el cliente (riesgo si se cierra la app). No hay eliminar gasto en la app. Cual?
3. Categoria (puntos 3 y 5): los gastos no tienen categoria. Hecho: dona de reparto por quien pago (Tu / Otro) y pestañas Todos/Pendientes/Liquidados. Falta "Balance / Por categoria" y dona por categoria: requiere campo categoria (API + formulario). Aprobar?
4. "Subir comprobante" (punto 4): hoy abre el formulario de nuevo gasto (que incluye comprobante). No hay endpoint para adjuntar a un gasto existente. Es lo esperado o debe adjuntar a gasto existente (API nueva)?
5. Alertas (punto 8): no hay datos de alerta con "comparacion" ni historial mas alla del Centro de actividad (log). Que alertas son (ej. gasto sobre promedio)? Necesita definicion y logica.
6. Onboarding (punto 9): hoy hay intro de 5 slides pre-login (con copy "7 días gratis"). El punto pide un asistente post-registro (hijo/a, custodia, plan) con datos reales, y "plan" toca paywall. Reescribir la intro con barra de progreso, o crear el asistente nuevo? Tambien: el copy "7 días gratis" choca con la preferencia "Comienza gratis".

## Locks

- Ninguno.

## Haciendo

- Fase 1 HECHO (ver LOG): 1 parcial, 3 parcial, 4, 5 parcial, 6, 7. Pendiente: 2, 8, 9 y partes de 1/3/5 (ver preguntas). Rama main, sin push.
- Libre. CC: separado el ícono de perfil (ahora solo personal: foto, tema, PIN, biometría, contraseña, dispositivos de confianza, notificación de custodia, cerrar sesión, eliminar cuenta — nueva `ProfileScreen`) de los ajustes de familia (invitación, split 50/50, registrar hijo, exportes, check-in — se quedan en `SettingsScreen`), con un menú de 3 puntos nuevo en el Dashboard ("Ajustes de Familia" / "Registrar hijo/a"). Verificado EN VIVO en Samsung Galaxy A55 (capturas de pantalla ADB): ambas pantallas quedan correctamente separadas, sin mezcla. `flutter analyze` 0 issues, `flutter test` 20/20 passing. Commit `6e45d62` ya en `origin/main`. Documentación actualizada (`README.md`, `docs/store-readiness-status.md`). **No se compiló AAB ni se tocó Play Console** — próxima versión espera autorización explícita de Cesar.

## Siguiente

- UX-1 HECHO (commit "Mensajes quinto destino"), verificado en A55: 5 destinos caben, toque >=48dp. S22 no conectado.
- UX-2 casi completo: ErrorRetryCard (Reintentar) en Gastos/Calendario/Diario/Mensajes via FamilyService.failedFetches; vacio con CTA en Mensajes (Gastos/Diario/Calendario ya lo tenian); pasos de recibo (Subiendo/Verificando/Guardando) + confirmacion al guardar gasto; haptica y error al enviar mensaje; Hero+visor en fotos del diario; pasos Preparando/Generando en PDF de gastos. Falta: Hero de recibos (se abren como archivo externo, no inline), paso 'Verificando' del PDF, haptica en confirmar custodia (ya existe en custody_banner), calculando 50/50 en liquidacion, verificar en A55.

- Reels v2 aprobados por el usuario (finales); mp4 en `marketing/reels-remotion/out/`.

## Bloqueado / en espera

- Nada bloqueado.

## Decisiones

- 2026-11-14 — Confirmado que `app-release.aab` embebe `proguard.map` automáticamente (API de Play bloquea re-subir `deobfuscationFile` por separado tras commit); actualizado `README.md` y `.gitignore`.
