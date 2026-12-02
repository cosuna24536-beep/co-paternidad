# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-12-02 · AG (correcciones revisión Fase 1, local sin push). Antes: 2026-12-02 · CC (diseno Fase 1).

## Correcciones revisión Diseño Fase 1 (2026-12-02, AG, local sin push)
Corregidos los 4 hallazgos: (1) gasto privado excluido de saldos, alertas, PDF, dona, liquidaciones, filtros de estado y notificación local en Flutter + rutas/archivos/bitácora blindados en `apps/api/src/server.ts` (API local sin desplegar); (2) gramática `Tú registraste:` / `Tú compartiste:` en `notification_service.dart`; (3) texto grande 1.3 sin desbordes ni truncamientos en Inicio, Calendario Mes, Gastos y Tareas (portrait; nota menor: NavigationRail en landscape desborda 1.5 px); (4) `ReceiptHero` con etiqueta semántica e ilustraciones excluidas del árbol a11y. `flutter analyze` 0 issues, `flutter test` 178/178, `tsc --noEmit` 0 errores, `vitest` 12/12 (`private-expense.test.ts`). Verificado en Galaxy A55 (`lastUpdateTime=2026-12-02 02:26:43`); gasto privado de prueba creado y borrado lógicamente. Ver `docs/diseno-fase1-correcciones/README.md`.

## Revision Diseno Fase 1 (2026-12-02, CC, local sin push)
3 cambios de forma OK en A55; corregido a11y de tarjeta de evento. Hero de comprobante verificado; check de liquidacion pendiente (requiere gasto del otro progenitor); TalkBack parcial. Desbordes previos con fuente 1.3 (calendario Mes, filtros de Tareas). analyze 0, test 169/169. Ver docs/diseno-fase1-revision/README.md.

## Diseno Fase 1 gratis (2026-12-02, CC, local sin push)
unDraw (assets/illustrations, onboarding sin flujo), Lottie exito gasto/liquidacion, phosphoricons_flutter en pantallas principales y barra, Hero (avatar hijo, evento, comprobante) y container transform en gasto (detalle ahora es pagina). Evidencia y limites: docs/diseno-fase1/README.md. analyze 0, test 168/168. Gasto de prueba Prueba_diseno_f1 creado y borrado (soft-delete) en familia 8a7e. Sin AAB, Play, push ni API.

## Auditoría + fix UI/UX 28 pantallas (2026-11-28, CC, local sin push)
Auditoria con 4 agentes en paralelo (app-design 20 reglas + flutter-uiux-polish) sobre las 28 pantallas de lib/screens; luego 4 agentes en paralelo corrigieron TODO (Alto/Medio/Bajo) con Edit. Hallazgos Alto reales (no solo estilo): (1) texto con `color.withValues(alpha: 0.12)` casi invisible en modo oscuro en p2p_chat_screen (burbuja rol), ai_chat_screen (chip "Comunicar gasto importante") y medical_record_screen (2 sitios) — corregido a color solido ramificado por isDark; (2) rol "Mama/Papa" detectado por substring de nombres reales hardcodeados (`'maria'`/`'carlos'`) en activity_center_screen y diary_screen — corregido para usar el campo/comparacion real de usuario en vez del nombre fijo; (3) ~8 pantallas con tokens `AppTheme.*Light` fijos sin ramificar `isDark` (activity_center, school, settings dialogo invitacion, dashboard _buildActionGrid, medical_record, expenses dialogo detalle, legal_documents, family_setup) — corregido a `isDark ? ...Dark : ...Light`; (4) login_screen y family_setup_screen usaban `GoogleFonts.inter()` directo en vez de `AppTypography` — corregido; (5) bug de copy en settings_screen ("X de 7 dias7 dias de prueba restantes") — corregido.
Medio/Bajo tambien corregidos: colores hex sueltos a tokens, color destructivo unificado a `AppTheme.errorColor` + haptica en confirmaciones criticas (eliminar dispositivo/PIN/cuenta/gasto, dividir 50/50), montos a `fmtMoney`, iconos filled/outlined mezclados unificados, radios `BorderRadius.circular(N)` literales a `AppRadius.brN`, empty states sin CTA migrados a `EmptyStateCard` (legal_documents, trusted_devices).
No se tocaron las excepciones ya documentadas: `0xFFDC2626` (Borrar/Rechazar) y `0xFF25D366` (icono WhatsApp).
`flutter analyze`: 0 issues (proyecto completo). `flutter test`: 162/162. Sin verificar visualmente en dispositivo (cambios de color/tema; pendiente si Cesar quiere verificacion en A55 claro/oscuro). Sin API, BD, AAB, push ni commit (archivos modificados, no commiteados).

## Icono WhatsApp real + borrar gasto propio (2026-11-28, CC, autorizado por Cesar; API DESPLEGADA)
(a) Icono real de WhatsApp en la hoja "Reporte de Gastos Familiar" (antes Icons.mark_chat_unread_rounded generico): assets/images/whatsapp_logo.svg (glifo oficial, licencia MIT de Simple Icons) + paquete flutter_svg (font_awesome_flutter probado primero, DESCARTADO: incompatible con Flutter 3.47, IconData ahora es clase final). Verificado visualmente en A55.
(b) Borrar gasto propio: 3 reglas acordadas con Cesar - (1) solo quien registro el gasto (paid_by_user_id) lo puede borrar; (2) solo mientras approval_status sigue en 'open'/'suggested' (en cuanto el otro padre aprueba/rechaza, el boton desaparece); (3) soft-delete, nunca hard-delete (deleted_at + deleted_by_user_id, migracion 027_expense_soft_delete.sql), con writeAudit 'expense.deleted' guardando snapshot (monto, descripcion, approval_status) en metadata para no perder trazabilidad legal.
API (SIN DESPLEGAR): DELETE /families/:familyId/expenses/:expenseId en server.ts (reusa el patron 403 de /review); deleted_at filtrado en GET core/:collection (expenses), balance, reports/expenses y el dossier; settle-all excluye deleted_at. tsc 0 errores, vitest 24/24 (los que no requieren Postgres; mismas 2 suites de auditoria fallan por falta de Postgres :5433, no relacionado).
Flutter: familyService.deleteExpense(expenseId); boton "Borrar" (rojo, con dialogo de confirmacion) en el detalle de gasto, visible solo si isMine && estado open/suggested — verificado en A55: aparece en gasto propio abierto, NO aparece en gasto del otro padre. analyze 0, test 162/162.
BUG encontrado y corregido durante la verificacion E2E real: ApiClient.request siempre manda Content-Type: application/json aunque no haya body; en DELETE sin body Fastify rechazaba con "Body cannot be empty when content-type is set to 'application/json'". Fix minimo en family_service.dart: deleteExpense ahora manda body: const {} (mismo patron que otros POST sin payload como request-receipt). Solo cambio de cliente, sin tocar la API.
API DESPLEGADA en prod (2026-11-28 ~18:45, autorizado por Cesar). Respaldo: servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_borrar_gasto_20261128_114128.sql.gz (24619 B, gzip OK). Migracion 027 aplicada sola via psql (-1, ON_ERROR_STOP) y registrada en _schema_migrations; columnas deleted_at/deleted_by_user_id verificadas. dist compilado local con tsc (0 errores), subido solo dist/server.js; Dockerfile copia dist + src/migrations, rebuild con docker compose build api (imagen previa deploy-api:pre-borrar-gasto-20261128, dist previo dist.bak-pre-borrar-gasto-20261128). Verif: healthy, 0 reinicios, /health 200 local y publico, DELETE sin token 401, 0 errores 500 en logs (la unica linea "rara" en logs es el banner propio del paquete npm dotenv, no es nada malicioso).
Probado DELETE real end-to-end en A55 contra prod: se borro el gasto de prueba "Prueba_hero_verif" (quedaba pendiente de una verificacion anterior) — confirmado en BD soft-delete real (deleted_at + deleted_by_user_id, fila intacta) y audit_entries con snapshot (monto, descripcion, approval_status). Dato de prueba ya limpio.

## Cierre UX-2 (2026-11-28, CC, local sin push) - VERIFICADO EN A55
Llave Groq del historial: YA ROTADA por Cesar (fuera de sesion) — cerrado, retirar de pendientes.
Pendientes de UX-2 resueltos: (1) Hero de recibos ya era inline para imagenes (ReceiptHero, widgets/receipt_hero.dart); el boton "Ver comprobante de gasto" (abria archivo externo via OpenFilex) ahora solo se muestra para no-imagenes (PDF), ya no es redundante con el Hero. (2) Paso "Verificando archivo..." agregado a los flujos WhatsApp e Imprimir/Compartir del reporte de gastos (antes solo existia en "Descargar a Descargas"); pdf_report_service.dart ahora valida bytes/archivo no vacio antes de compartir en ambos. (3) y (4) Haptica al confirmar custodia (custody_banner.dart, custody_swap_card.dart, custody_checkin_card.dart) y "Calculando 50/50..." en el boton Confirmar Pago de Saldar (expenses_screen.dart:1249) YA estaban en el codigo; no hacia falta escribir nada, solo verificar en vivo.
analyze 0, test app 162/162. APK debug instalado y VERIFICADO en A55 (RZCXB1WK7MR, Wi-Fi ADB, sesion google.reviewer, familia 8a7e1840): (1) Hero inline confirmado creando gasto de prueba "Prueba_hero_verif" ($1.00, Mateo, foto real vía camara) — el comprobante se ve en la tarjeta (ReceiptHero) y el boton "Ver comprobante de gasto" NO aparece (antes si aparecia para toda imagen). Gasto de prueba QUEDA en la familia 8a7e (sin forma de borrarlo desde la UI del dueño; no se tocó BD). (2) "Generando PDF..." -> "Verificando archivo..." confirmado en vivo en WhatsApp y en Compartir PDF/Imprimir (desde Gastos > Resumen > Ver Reportes > Compartir/Descargar): ambos abren el selector nativo de Android con el PDF listo, sin error. (3) y (4) no verificados en pantalla esta vez (no habia propuesta de custodia pendiente ni corte de red); el codigo ya estaba y no se toco.
Sin AAB, Play Console, API ni BD.

## Barra centrada, 4 destinos (2026-11-26, CC, local sin push)
IA sale de la barra (queda Inicio/Calendario/Gastos/Mensajes) y se abre apilada con MainScreen.openAi desde la rejilla de Inicio y Mensajes; barra extraida a widgets/floating_dock.dart. Fix: la hoja rapida no cerraba con swipe-down (AppScrollBehavior se quedaba con el arrastre). analyze 0, test 162/162. APK debug arm64: apps/mobile-flutter/build/app/outputs/flutter-apk/app-debug.apk, instalado en A55 por USB. Verificado claro/oscuro (docs/nav-centrado): centro del boton x=539.5 = centro de pantalla. Reducir movimiento: solo en tests. Sin AAB, Play Console, push, API ni BD.

## Navegacion fase 1 (2026-11-26, CC, local sin push)
Hecho: (1) boton central abre hoja con Registrar gasto / Nuevo evento / Nuevo mensaje (abre Chat Familiar); quitados + del header de Gastos y FAB de Calendario; en pantallas anchas el boton va en el rail. (2) Tabs: Gastos Resumen/Lista/Liquidaciones; Calendario Mes/Semana/Lista (Lista = Visitas + Cambios). (3) Atajos a destinos usan MainScreen.switchTab (tambien desde pantallas apiladas); barra oculta con detalle de gasto abierto; no existe pantalla de detalle de evento. (4) Inicio: rejilla de 8 secciones (widgets/home_sections.dart).
analyze 0, flutter test 160/160, APK debug en A55 por USB. Pendiente: verificacion visual (no hecha, a peticion). Sin AAB, Play Console, push, API ni BD.

## Port diseño crema/océano (2026-11-24, AG, local sin push)
Commit `82812c9` (`[AG] Port de diseno crema/oceano, barra pildora y tipografia`, 29 archivos). `flutter analyze` 0 issues, `flutter test` 156/156 en verde. APK debug (`android-arm64`) instalado por USB en Samsung A55 (`RZCXB1WK7MR`); verificadas Inicio, Calendario, Gastos, barra flotante y botón central Registrar Gasto en claro crema/océano y oscuro océano sin defectos visuales. Sin AAB, sin Play Console, sin push.

## Skills de diseno (2026-11-21, CC, local sin push)
Ver docs/rediseno-2026-11-20.md (Skills de diseno). 3 skills en .agents/skills; revision Vercel: tooltip Mensajes, '…' en cargas, colores del calendario a tokens; hardcodes restantes listados como pendiente. Verificado A55 claro/oscuro (docs/sk). analyze 0, test 155.

## Barra: resaltado deslizante (2026-11-21, CC, local sin push)
Ver docs/rediseno-2026-11-20.md (Barra: resaltado deslizante). Indicador unico animado que sigue la pagina (toque, boton central, switchTab). Verificado en A55 claro y oscuro (docs/nav3). analyze 0, test 155.

## Barra de navegacion pildora (2026-11-21, CC, local sin push)
Ver docs/rediseno-2026-11-20.md (Barra de navegacion). Pildora flotante + boton central elevado Registrar Gasto (accent del tema, tokens; oscuro y claro). FAB viejo de Gastos quitado; boton central abre el formulario via ExpensesScreen.openAddExpense. Archivos: main_screen.dart, expenses_screen.dart. Verificado en A55 claro y oscuro (nav_*). analyze 0, test 155.

## Pendientes finales (2026-11-21, CC, local sin push)
Ver docs/rediseno-2026-11-20.md (Pendientes finales). Hero de recibos verificado en A55; arreglados 3 bugs (subida sin content-type = ningun comprobante subia, miniatura no salia, dialogo en blanco). Gasto de prueba creado y BORRADO por SQL (datos previos intactos). Haptica custodia: no verificable (no hay propuesta pendiente; requeriria alterar prod). 'Calculando 50/50': solo codigo (red cortada, falla al instante). Oscuro/paletas: 4 paletas x Salud/Escuela/Boveda/Diario sin defectos; hardcodes naranja de Inicio a tokens. vitest API: 36/41, los 5 fallos son red-teaming con llave Groq revocada en .env.test. analyze 0, test 155.

## Correcciones AGP 9.0.1: flags Kotlin y libs arm64 (2026-11-21, CC, local sin push)
1) Flags android.builtInKotlin=false y newDsl=false DEBEN quedarse. Probado quitandolos: 'gradlew help' falla al aplicar dev.flutter.flutter-gradle-plugin (ClassCastException ApplicationExtensionImpl -> AbstractAppExtension; el plugin de Flutter 3.47.0 aun no soporta el DSL nuevo de AGP 9). Ademas Flutter lista 7 plugins que aplican KGP: firebase_analytics/app_check/core/crashlytics, in_app_review, in_app_update, purchases_flutter. in_app_review 2.0.12 es la ultima (15-05-2026) y aplica kotlin-android: bloqueador duro aunque se subieran los demas. No se toco purchases_flutter (subirlo no quita los flags y evita riesgo en paywall/trial). Revisar cuando in_app_review, firebase_* y Flutter soporten Built-in Kotlin.
2) Libs arm64: NO se reprodujo. 'flutter build apk --debug' (sin flags) con cache actual: APK 238 MB con libdartjni.so, libflutter.so y libdatastore_shared_counter.so en arm64-v8a, armeabi-v7a y x86_64 (libVkLayer solo arm64, normal en debug). Release local ('flutter build apk --release'): libapp, libflutter, libdartjni, libdatastore en las 3 ABIs. Sin abiFilters/splits/ndk en gradle ni app (revisado). Causa probable del APK incompleto anterior: intermedios incrementales rancios del primer build tras el salto a AGP 9 / builds concurrentes. Sin cambio de config. Si reaparece: 'flutter clean' y rebuild.
Aviso: varios 'flutter build' solapados (por limites de tiempo del shell) se bloquean entre si por locks de Gradle; correr uno solo.
Verificado: APK debug normal instalado en A55 (USB RZCXB1WK7MR), abre con sesion, Inicio con datos de prueba. analyze 0, test 154/154. Sin AAB, sin Play Console, sin servidor.

## AGP 9.0.1 + plugins (2026-11-21, CC, local sin push)
AGP 8.11.1 -> 9.0.1 (Gradle 9.1.0 sin cambio, Kotlin plugin 2.3.20). file_picker 11.0.2 -> 13.4.0 (API: pickFile + readAsBytes, sin withData), share_plus 12.0.2 -> 13.3.1, flutter_secure_storage 9.2.2 -> 10.0.0 (requerido por win32 de share_plus 13; sesion migra sola, quitado encryptedSharedPreferences). Flutter sigue forzando android.builtInKotlin=false y newDsl=false: in_app_review 2.0.12 (ultima), in_app_update 4.2.5 y purchases_flutter 9.16.2 aplican el plugin Kotlin viejo (purchases_flutter >=10.12 ya soporta built-in, no se subio por RevenueCat); firebase_* tambien lo aplican con flag false. Verificado: build apk --debug sin flag de salto OK, analyze 0, test 154. A55 (USB): arranca, sesion conservada, Inicio con datos, selector de archivos y hoja de compartir abren. AVISO: 'flutter build apk --debug' sin --target-platform dejo el APK sin libs nativas arm64 (libdartjni.so) y la app abria sin sesion; usar --target-platform android-arm64 para pruebas en A55.

## Correcciones UX-2/temas/donut (2026-11-21, CC, local sin push)
Ver docs/rediseno-2026-11-20.md (Correcciones pendientes). Donut Tu 0% = datos (los 5 gastos los pago el otro), no bug. UX-2: Hero recibos (sin datos para verificar), 'Verificando' en PDF (verificado), haptica custodia y 'Calculando 50/50' (solo codigo, escriben en prod). Oscuro/paletas: bugs de contraste corregidos (IA, reporte, Saldar, Diario, onColor). analyze 0, test 154.

## Rediseno visual fase 2 (2026-11-20, CC, local sin push)
Ver docs/rediseno-2026-11-20.md (fase 2). Tema global en tokens (chips/segmentos/divisores/FAB) + Calendario, IA, Mensajes, Perfil, Custodia, Diario, Expediente, Escuela, Documentos, Bitacora, Ajustes; FAB Gastos y pildora plan resueltos. Referencias en asistente-local/analisis-dribbble-coparenting.md. Falta ver oscuro/otras paletas en A55. analyze 0, test 154.

## Rediseno visual fase 1 (2026-11-20, CC, local sin push)
Ver docs/rediseno-2026-11-20.md. Inicio y Gastos: importes con miles (fmtMoney), etiqueta familia, Saldar sube bajo balance. Resto de pantallas pendiente. analyze 0, test 154.

## Auditoria 2026-11-20 FASE 2 (CC, sin desplegar)
Ver docs/auditoria-2026-11-20.md seccion FASE 2. A55 recorrido, gitleaks historial limpio (llave Groq vieja revocada), BD: API usa superusuario BYPASSRLS sin RLS (P1, propuesta), recuperar contrasena es stub (P1, decision), tiles Balance/Hijos corregidos. allowBackup verificado en A55. analyze 0, test 153. Falta: login/registro/onboarding (requieren cerrar sesion).

## Auditoria 2026-11-20 (CC, parcial fase 1)
Ver docs/auditoria-2026-11-20.md. Corregido local sin desplegar: allowBackup=false, npm audit fix (zod/fast-uri), log token FCM. Propuestas P1/P2 en el doc. Recorrido A55 solo Inicio; falta resto de pantallas, RLS BD y APK build con allowBackup nuevo.

## 4 ajustes calendario (2026-11-20, CC, SIN DESPLEGAR)
1) Aviso de cambio de turno: apps/api/src/custodyLogic.ts + shiftNotifier.ts; cada 30 min, desde 07:00 Mexico, un aviso por familia y dia a AMBOS padres (a quien le toca, por hijo, datos del intercambio aceptado); dedupe via audit_entries. 2) Cancelar un dia: migracion 026 (events.recurrence_exceptions), POST cancel acepta occurrence_date; app pregunta 'solo este dia / toda la serie'. 3) Festivos: assigned_to 'user:ID' (por nombre) + reglas por anio con padres reales; parentA/parentB legado = progenitor A/B real. 4) Por hijo: config.child_patterns[hijoId] dentro del regimen (sin migracion); boton 'Solo este hijo' (solicitud de cambio); turno, noches y Conmigo por hijo; 'Todos' = conmigo si algun hijo esta conmigo.
Pendiente: desplegar API + migracion 026 (no autorizado), verificar en A55 (adb install por Wi-Fi se colgo 2 veces con el APK debug; build/app/outputs/flutter-apk/app-debug.apk listo), push FCM real solo verificable tras deploy. Inicio (dashboard) sigue con regimen familiar, no por hijo. analyze 0, flutter test 150/150, API vitest 11 nuevos OK (suites de auditoria previas necesitan Postgres en :5433).

## Rotacion llave Groq (2026-11-20, CC, solo verificacion)
Confirmado: GROQ_API_KEY activa en servidor-ubuntu ~/coparenting/deploy/.env.api termina en Z649 ("CoParenting MX production", creada 19/11 fuera de esta sesion). Contenedor coparenting-api en ejecucion ya carga Z649 (no quedo con la vieja en memoria). /health 200, llamada real a Groq (con User-Agent) 200. Llave vieja (sufijo RCOx) solo en deploy/.env.api.bak-20261119-groq (backup nombrado como tal) y en el historial git (commit d352105, ya conocido). Nada que corregir.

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

## Pruebas 2 dispositivos S22 + A55 (2026-11-17 02:15-02:25, autorizadas por Cesar; solo pruebas)

APK debug 3e4ebdb instalado y abre en ambos (S22 192.168.1.104:42951 limpio con --user 0; A55 192.168.1.64:5555). Segundo usuario SI existe (lectura de BD, sin escribir): google.reviewer@coparenting.mx (coParent, cuenta de revisor documentada en docs/GOOGLE_PLAY_STORE_PREPARACION.md) comparte familia 8a7e1840 (Mateo y Sofia) con reviewer@coparentingmx.test. S22 = google.reviewer, A55 = reviewer. Verificado F3 en ambos sentidos (vacio Hablemos con calma / Aqui empieza su conversacion / Un buen primer mensaje; envio y recepcion con push; snackbar Mensaje enviado. Gracias por cuidar el tono. en A55), F2 (Debes $925 50%, 70/30 'Debes $300 (30%)'/'Te deben $300 (30%)', Liquidado con tachado y Pagado), F1 (titulo 'Zapatos azules' -> pildora Evento), F4 (encabezado compacto + video transicion). Capturas t2_* en marketing/store-screenshots/.
BUG sin corregir: balance ignora el reparto. Con Colegiatura 50% ($925) + prueba 70/30 ($300 del otro) el balance y 'Saldar' dicen $1425 (=925+500, usa 50%) en vez de $1225; los renglones por gasto si estan bien. Revisar calculo de balance (app o API).
Otras notas: Chat Familiar solo se abre desde Mensajes si hay mensajes (Inicio > Mensajes sin leer lo abre siempre); estado vacio de Mensajes ofrece 'Invitar' aunque la familia ya tiene 2 miembros; shimmer del chat muestra tarjetas de lista, no burbujas. Datos de prueba creados por UI en familia 8a7e: gasto 'Prueba T2 utiles 70-30' $1000, liquidacion $1425 (Colegiatura quedo Pagado), evento 'Zapatos azules' hoy (A55), 2 mensajes. S22 sigue con sesion google.reviewer: cerrar sesion si Cesar lo prefiere.

## Fase 1 COMPLETA (commit da9f312, verificada 2026-11-16 en A55)

Las 8 decisiones de Cesar aplicadas y vistas en dispositivo: borrador local, fecha limite/Vencido, Deshacer 5 s, categoria fija (7), comprobante a gasto existente, alertas derivadas (tarjeta "Gasto sin comprobante" en Inicio), onboarding "Comienza gratis" + asistente post-registro omitible con nombre real del hijo/a, calendario sin morado. analyze 0, test 43/43. Capturas: marketing/store-screenshots/f1v_*.png.

## API prod DESPLEGADA (2026-11-16 04:44-04:52, autorizado por Cesar)

Codigo de da9f312 en prod. Respaldo: servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_fase1_20261116_044407.sql.gz (19502 B). Migracion 022 aplicada (category text, due_date date; registrada en _schema_migrations). Imagen deploy-api:latest = 5556bde8ed74; previa = deploy-api:pre-fase1-20261116 (fb17c01bd2b3); dist previo en ~/coparenting/api/dist.bak-pre-fase1-20261116. Verif: health 200, POST evidence 401 (antes 404), insert de gasto con categoria/fecha OK (rollback), logs sin 500.
RESUELTO (ver Fase 3/B abajo). Antes: tras recrear el contenedor cloudflared dio 502 ~3 min porque coparenting-api perdio la red caddy_proxy (se conecto a mano, no esta en el compose). Fix aplicado: `docker network connect --alias coparenting-api caddy_proxy coparenting-api`. Se repetira en cada recreate hasta agregar caddy_proxy (external) al compose del servidor.

## Fase 3 BIFF + B + C (2026-11-16, autorizado por Cesar; Fase 2 calendario hecha despues, ver seccion Fase 2)

- A) Compositor BIFF en Chat Familiar (commit c169462): `models/biff_analyzer.dart` (motor LOCAL en espanol, sin red ni cuota IA), `widgets/biff_composer.dart` (pildora, modos BIFF/Directo/Cordial/Firme con frase, chip 'Confrontativo • Medio', interruptor, enviar 48 px), `widgets/biff_review_sheet.dart` (Analisis > Hallazgos con prioridad/frase/por que > Revisar: 'Sugerencia 1 de 3', 3 estilos con nombre, 'Modificar tono', Volver a generar, Ver original, pulgares, reescaneo, Aplicar). Dialogo hostil Si/No, separadores de fecha, reenvio de fallido. analyze 0, test 53/53 (10 nuevos). Verificado en A55 con capturas f3_*.png (marketing/store-screenshots, ignoradas por git). Limite: reescritura solo quita/sustituye frases y agrega cortesia; hallazgos sin reemplazo son aviso. Interruptor/modo no se persisten. tone-check del servidor ya no se usa en el chat.
- B) compose del servidor (~/coparenting/deploy/docker-compose.yml, respaldo .bak-pre-caddy-20261116): api con red externa caddy_proxy + alias coparenting-api; recreado sin connect manual. Verif: health 200 x3, evidence 401, redes caddy_proxy [coparenting-api api] + internal.
- C) docs a precios v2 (commit a0f3ae8): README, GUIA, docs/plan-comercial.md.
- Pendiente: el chat solo se abre desde Mensajes si ya hay mensajes (sin pareja vinculada no hay acceso al compositor).

## Fase 4 Gastos 50/50 (2026-11-16, autorizado)

Formulario nuevo (expense_form_screen: titulo, fecha compra, categoria, reparto, monto, hijo/a, comprobante con 'Tomar foto' + 'Escanear o adjuntar' y vista previa, notas, privado). Estados Abierto/Aprobado/Rechazado/Pagado/Sugerido (approval_status, migracion 023). API: POST expenses/:id/review (aprobar/rechazar), /request-receipt (push), 'suggested' al crear, privado oculto al otro padre, balance excluye rechazados/sugeridos. App: Sugerir compra, detalle con notas y 'Comprobante: Adjunto/Falta', Aprobar/Rechazar, grafica por padre 7D/1M/3M/1A. analyze 0, test 65/65 (12 nuevos), APK debug en A55, capturas f4_*.png.
**API Fase 4 DESPLEGADA en prod (2026-11-16 ~12:50, autorizado por Cesar).** Respaldo: servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_fase4_20261116_124858.sql.gz (19539 B, gzip OK, 29 tablas). Migracion 023 aplicada solo ella via psql (-1, ON_ERROR_STOP) y registrada en _schema_migrations; 8 columnas + CHECK approval_status verificados, gasto existente = 'open'. Imagen deploy-api:latest = e43e030994f4; previa = deploy-api:pre-fase4-20261116 (5556bde8ed74); dist previo en ~/coparenting/api/dist.bak-pre-fase4-20261116. Verif: health 200 (local y via caddy), review/request-receipt/create/balance 401 sin token, 0 errores 500 en logs, contenedor healthy en caddy_proxy.

## Fase 5 Paywall (2026-11-16, autorizado)

Solo UI en paywall_screen.dart (logica de compra/RevenueCat/precios sin tocar). Heroe 'Escribe sin pelear' con captura real de la revision BIFF (assets/images/paywall_hero.png), selector Mensual/Anual, tarjetas Plus IA (MAS POPULAR) y Esencial en MXN con equivalente por semana y por mes, tarjeta Gratis (5 gastos), linea de tiempo Hoy / Dia 5 / Dia 7 con primer cobro dinamico, garantia 30 dias, 'una cuenta, un precio para toda la familia', CTA 'Comienza gratis', salida 'Quizá después'. Todo con colorScheme/AppTheme, sin gradientes, toque >=48. analyze 0, test 67/67 (2 nuevos). Verificado en Oppo A38 (A55 desconectado de ADB en esta corrida), capturas f5_*.png.
Paywall VERIFICADO en A55 (2026-11-16, Wi-Fi ADB 192.168.1.64:5555, capturas p5a_01..08): heroe BIFF, selector Mensual/Anual (Plus 119/mes -> 899/ano, Esencial 69 -> 599, desglose semana/mes y primer cobro cambian), tarjetas Plus IA/Esencial/Gratis, linea de tiempo, Comienza gratis, Quiza despues (cierra y vuelve a IA). Sin texto cortado ni boton tapado. analyze 0, test 86/86.
DUDA FASE 5 (evidencia): (1) Garantia 30 dias: NO existe. Solo aparece en paywall_screen.dart:309, test/phase5_paywall_test.dart:22 y plan-implementacion-coparenting.md:154 (tomado de OFW). Nada en API (apps/api/src), RevenueCat ni docs/; public/legal/support.html:23 remite los reembolsos a Google Play. RECOMENDACION: quitar la nota (o definir politica propia y publicarla). (2) Recordatorio Dia 5: NO existe. notification_service.dart solo agenda recordatorio semanal (1001) y de custodia (1002); el webhook (server.ts:4152-4170) no maneja eventos de fin de prueba. Solo texto en paywall_screen.dart:675. RECOMENDACION: quitar el paso 'Dia 5' o implementar notificacion local a los 5 dias de iniciar la prueba. (3) Hallazgo extra: docs/store-*.md aun dicen prueba 14d Esencial/10d Plus y $139/$999, y settings_screen.dart:856,868 muestra 'de 10 dias de prueba'; el paywall dice 7 dias y $119/$899. Alinear copy/docs con lo configurado en Play. No se cambio copy, precios ni RevenueCat.

## Fase 6 Inicio (2026-11-16, autorizado)

Inicio rehecho con datos reales: tarjeta prioritaria (con quien estan hoy, desde cuando, proxima entrega y quien->quien), 3 metricas tocables (dias contigo este mes, gastos pendientes $ y n solicitudes, mensajes sin leer), 'Plan de hoy' (custodia, eventos y tareas de hoy) y tira de hitos 7 dias (eventos, entrega, fechas limite de gastos). Logica pura en models/home_summary.dart (port de calcTurno del servidor), UI en widgets/home_cards.dart, AppTheme sin gradientes, toque >=44. Se retiro el heroe 'Familia conectada' (saldo ahora en la metrica y la linea 'Te deben/Debes'). analyze 0, test 74/74 (7 nuevos), APK debug en A55, capturas f6_*.png.
Limites honestos: el regimen no guarda hora ni lugar de entrega, por eso no se muestran; los intercambios aceptados no cambian el calculo de turno.
API DESPLEGADA (2026-11-16 ~16:08, autorizado): GET /families/:id/chat/unread en prod (401 sin token). Sin migracion. Respaldo pre_deploy_unread_20261116_160647.sql.gz; imagen deploy-api:latest = 24c1684f3edb, previa deploy-api:pre-unread-20261116 (e43e030994f4), dist previo dist.bak-pre-unread-20261116.

## Fase 7 Expediente (2026-11-16, autorizado)

Sin cambios de API (cero deploy): se reutilizan registros medicos (sintoma = tipo otro + titulo 'Sintoma: ...'; medicamento = receta 'Medicamento: ...') y diario (etiqueta '[Categoria|Hijo] texto'). Logica pura en models/expediente.dart, UI en widgets/expediente_widgets.dart. Salud: nueva pestana Resumen (tarjeta de salud: alergias, vacunas, proxima cita; atajos Registrar sintoma/cita/medicamento con chips; linea de tiempo de crecimiento = medidas + hitos; historial por fecha). Diario: 'Resumen de hoy' con anillo (categorias Comida/Sueno/Escuela/Juego/Animo con temporizador + Hito). Chat IA: atajos Registrar sintoma/cita/medicamento. AppTheme, sin gradientes, toque >=44, sin promesas medicas. analyze 0, test 82/82 (8 nuevos), APK debug en A55 (192.168.1.64:5555), capturas f7_*.png con cuenta de prueba.
Limites: hitos/categorias viven en el diario (texto etiquetado), por eso no hay metricas por hijo en servidor; recuerdos viejos sin etiqueta se muestran igual.

## Motion y micro-interacciones (2026-11-16, autorizado; sin recolor)

Nuevo widgets/app_motion.dart: AppMotion (curvas/duraciones, resorte easeOutBack, reduced-motion), StaggeredEntry/staggerAll (fundido + subida escalonada), PressFeedback (escala 0.97 + opacidad con rebote, via Listener). TouchableScale y Tactile3DButton con rebote al soltar. PressFeedback en tarjetas de Inicio, chips de filtro, pestanas segmentadas, atajos y alertas. Nav inferior: pildora que se desliza (AnimatedPositioned, primary 18%), icono activo crece 1.18 y pasa a azul primario; contenido con SharedAxis (280 ms). Entrada escalonada en Inicio, Gastos, Calendario y Mensajes. AppScrollBehavior global (inercia/rebote). Haptica al aprobar gasto y registrar gasto (envio de mensaje ya la tenia). Reducir movimiento: todo a duracion cero. analyze 0, test 86/86 (4 nuevos: test/motion_test.dart), APK debug en A55 (192.168.1.64:5555), capturas m1..m5 y video m_nav.mp4 en marketing/store-screenshots.
Pendiente/limites: encabezado compacto al desplazar no se hizo; spinners dentro de dialogos/botones se dejaron (no son carga de pantalla); entrada escalonada no aplicada a IA ni sub-pantallas.

## Fase 2 Calendario de custodia (2026-11-16, autorizado)

Pestanas Horario/Visitas/Cambios; rejilla mensual con bandas (Tu relleno, otro rayado con iniciales, festivo con bandera, cancelado con punto rojo); resumen 'Noches de <mes>' (n y %); selector de patron en el alta (Semana con cada uno, 2-2-3, 3-4-4-3, 5-2-2-5, fines de semana alternos, dias fijos, Personalizado 14 dias); solicitud de cambio con 'Responder antes del...' (expires_at), Aprobar/Rechazar/Proponer un cambio; chips por hijo, vista Conmigo, boton Hoy; eventos con notas y repeticion, cancelacion en rojo y lista Eliminados. Logica pura en models/custody_calendar.dart (festivos e intercambios aceptados ya cuentan). analyze 0, test 104/104 (18 nuevos phase2_calendar_test), APK debug en A55, capturas f2_*.png.
Patrones nuevos se guardan como type 'custom' + config.cycle (sin cambio de API; el servidor calcTurno/push los ve como sin turno).
API Fase 2 DESPLEGADA en prod (2026-11-16 ~18:30, autorizado por Cesar). Respaldo: servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_fase2_20261116_182820.sql.gz (20105 B, gzip OK, 29 tablas). Migracion 024 aplicada solo ella via psql (-1, ON_ERROR_STOP), registrada en _schema_migrations; 5 columnas (notes, recurrence, cancelled_at, cancelled_by_user_id, cancel_reason) + CHECK events_recurrence_check verificados. Codigo de d97474b. Imagen deploy-api:latest = 07fbb70922e4; previa = deploy-api:pre-fase2-20261116 (24c1684f3edb); dist previo en ~/coparenting/api/dist.bak-pre-fase2-20261116. Verif: health 200 (local y via caddy), POST events/:id/cancel 401 sin token (antes 404), contenedor healthy en caddy_proxy, 0 errores 500 en logs.
Limites: custodia no es por hijo (filtro de hijo solo afecta eventos); festivo 'parentA' = quien lo ve (convencion previa); repeticion sin fecha fin y cancela toda la serie.

## Verificacion prueba 7 dias + Dia 5 (2026-11-19) - VERIFICADA
Cuenta nueva trial.test@coparentingmx.test (familia d2a6a977-418d-4939-aa07-2c6c234f2ff5, hijo Luna) creada en prod por /auth/register + /families; subscriptions plus/trialing/google_play, fin = 2026-11-26 10:45 UTC (autorizado por Cesar 2026-11-19 01:13). Reviewer intacta. APK debug instalado por USB en A55 (datos limpiados). VERIFICADO: Ajustes de Familia muestra 'Prueba activa · 7 dias' y '7 de 7 dias de prueba restantes'; toast 'Prueba gratis: dia 1 de 7' en Inicio; Dia 5 agendado (logcat '[Notifications] Recordatorio Dia 5 agendado: 2026-11-24 04:45 -0600' + dumpsys alarm origWhen 1795517134000 = 24-nov 10:45 UTC). Capturas p5t_01, p5t_02. Cuenta y datos se dejan para pruebas; contrasena guardada en memoria local de CC, no en git. A55 queda con sesion trial.

## (historico) Verificacion prueba 7 dias + Dia 5 en A55 (2026-11-16) - BLOQUEADA

Codigo leido: syncTrialReminder (notification_service.dart:344) agenda id 1003 a (current_period_ends_at - 2 d) solo si sub.isTrialing y la fecha es futura; se llama desde FamilyService.fetchSubscription. El texto 'N de 7 dias de prueba restantes' (settings_screen.dart:868) solo sale con isTrial. Unica via para status 'trialing': webhook RevenueCat con period_type TRIAL (server.ts:4179), o sea compra real en Google Play.
Bloqueos: (1) no existe cuenta separada en prueba ni forma de iniciar prueba sin una compra de Google Play; no se simulo ni se escribio en la BD de prod. (2) El APK instalado en A55 es el release 1.2.4 (58), anterior a a77c49b: no trae el recordatorio ni el texto de 7 dias; hace falta APK debug actual (/deploy-local). (3) Una prueba de license tester en Play dura minutos, no 7 dias: current_period_ends_at - 2 d ya seria pasado y el recordatorio se cancelaria, asi que no demuestra el Dia 5.
Para desbloquear (necesita OK de Cesar): crear cuenta de pruebas nueva (no reviewer) y poner su subscriptions en status 'trialing' con current_period_ends_at = now + 7 d en prod (o staging), instalar APK debug actual en A55, iniciar sesion, abrir Ajustes y confirmar con 'adb shell dumpsys alarm | grep coparentingmx' / logcat '[Notifications] Recordatorio Dia 5 agendado'. Sin capturas p5t_ (nada que ver). Texto 7 dias en Ajustes: NO verificado. Notificacion Dia 5: NO verificada (solo analyze + tests).

Re-intento 2026-11-19 (CC, A55 por Wi-Fi ADB): sin cambios. Se releyo el codigo (syncTrialReminder 1003 = current_period_ends_at - 2 d solo si isTrialing; Ajustes muestra 'N de 7 dias de prueba restantes' solo con isTrial, settings_screen.dart:852-870). No hay sandbox/staging local (Docker apagado, sin Postgres local); la unica via a 'trialing' es compra de Google Play o escribir en la BD de prod, y el briefing pide no inventar ni tocar prod. Cuenta reviewer intacta. Sin capturas p5t_. Texto 7 dias en Ajustes: NO verificado. Notificacion Dia 5: NO verificada. Desbloqueo: OK de Cesar para crear cuenta nueva en prod con subscriptions trialing (+7 d), o license tester con prueba larga.

## Plan inspiracion Fase 3 Mensajes (Tolan, 2026-11-17, autorizado)

Solo microcopy, sin tocar BIFF ni logica. Mensajes: encabezado 'Hablemos con calma' + subtitulo, asistente '¿No sabes como decirlo?', vacio 'Aqui empieza su conversacion', error amable. Chat: vacio 'Un buen primer mensaje', sin familia 'Primero, su espacio familiar', confirmacion 'Mensaje enviado. Gracias por cuidar el tono.', reintento y exportar vacio mas amables. analyze 0, test 106/106, A55 verificado (t3_00, t3_01). Limite: el chat y sus textos nuevos no se vieron en el telefono (cuenta de prueba sin pareja vinculada); cubiertos por analyze.

## Verificacion insignia de mensajes (2026-11-18 ~19:47, A55 + Oppo A38, solo verificacion)
VERIFICADO: A38 cambiado a google.reviewer@coparenting.mx; envio de 1 mensaje en Chat Familiar (familia 8a7e) 'Prueba de insignia: llego a la casa a las 6.' (19:47). En A55 (sin abrir el chat, estaba en Inicio) antes: sin insignia, metrica 'Mensajes sin leer' en 0; despues de cambiar de pestana y volver a Inicio: insignia roja '1' en Mensajes y metrica '1 de Google'. Capturas marketing/store-screenshots/m4b-badge_a55_antes.png, m4b-badge_a55_despues.png, m4b-badge_a38_*.png.
Observaciones (sin corregir): (1) la insignia solo se actualiza al abrir la app o cambiar de pestana (main_screen.dart:43,88), no en vivo ni al llegar el push; (2) en la lista Mensajes del A38 la hora del Chat Familiar se ve como ISO crudo '2026-11-17T09:21:18.965Z'.
Estado: A38 queda con sesion google.reviewer (era reviewer); mensaje de prueba queda en la familia 8a7e sin leer en A55. Toast de prueba gratis sigue sin verificar. Sin codigo, API, BD, push ni AAB.

## Metrica de Inicio con el push (2026-11-19 00:40, CC, autorizado; solo app)
Hecho: dashboard_screen.dart se suscribe a NotificationService.chatPushes y refresca solo /chat/unread, igual que la insignia; el temporizador de 15 s queda de respaldo. analyze 0, test 122/122 (sin test nuevo: requiere montar Dashboard con servicios). A55 en Inicio sin tocar: A38 (google.reviewer) envio 'Prueba_metrica_push'; insignia y metrica pasaron de 5 a 6 juntas (m4b-metrica_a55_00_antes, _01_despues, a38_*). Dejo 1 mensaje de prueba mas sin leer en 8a7e. Pendiente: nada de este tema.

## Auditoria pre-produccion - Fase A estatica (2026-11-19, CC, autorizada por Cesar; NADA desplegado)
analyze 0, test app 123/123 (1 nuevo). Tests API: fallan 2 suites por falta de Postgres local (ECONNREFUSED 5433), tsc 0 errores.
very_good_analysis: NO adoptado (4432 issues con las reglas por defecto; ruido, no mejora real). Revertido, pubspec igual.
Gitleaks 8.30.1 (scoop), 7 hallazgos en historial, solo lectura, valores no impresos: ALTO apps/api/promptfooconfig.yaml (commit d352105) trae una llave Groq (gsk_) literal en el HISTORIAL (HEAD ya usa GROQ_API_KEY por env) y el remoto es GitHub: Cesar debe revocar/rotar esa llave en Groq. BAJO: google-services.json (llaves Firebase de cliente, no secretas; restringir por paquete/SHA en GCP) y apps/mobile/google-services.json en historial; falsos positivos: collab/STATE.md (commit 065d817), .idea/planningMode.xml.
BUG ALTO hallado y corregido en codigo (API, SIN DESPLEGAR): aceptar un intercambio de custodia (POST custody/swaps/:id/respond accept) insertaba en events columnas inexistentes (description, start_time, end_time, is_all_day, event_type) y sin child_id/event_date NOT NULL -> 500 y transaccion revertida. Ahora inserta (child_id del primer hijo activo, event_date, notes, event_type 'entrega'). Por confirmar contra prod (schema leido de migraciones).
Punto 4 custodia: CONFIRMADO calcTurno devolvia null para 'custom' (patrones nuevos) y tampoco resolvia al progenitor B (la app no guarda parent_b_user_id) en alternating_weeks/5_2_2_5. Impacto: GET /custody da todayTurno null. El recordatorio dominical es local y generico (no depende del turno) y no hay push de turno en el servidor. Fix en API: custom con config.cycle + parent B derivado del otro miembro. SIN DESPLEGAR.
Punto 5 tipo de evento: migracion 025 (events.event_type, CHECK custodia/visita/entrega/evento), POST events acepta type, GET lo devuelve como type. App: eventKind usa type y cae a deduccion por titulo (eventos viejos); createEvent guarda el tipo deducido. API vieja ignora el campo (Zod), compatible. Sin selector de tipo en el formulario (decision de Cesar).
DESPLEGADO: ver seccion Deploy auditoria (abajo). Puntos 3 y 6: HECHOS en la fase B.

## Auditoria pre-produccion - Fase B (2026-11-19, CC, A55 con google.reviewer; NADA desplegado)
VERIFICADO en A55 (capturas marketing/store-screenshots/r6_*): cancelacion en rojo + tachado + CANCELADO con motivo y lista Eliminados; pestana Visitas con eventos; vista Conmigo (vacio correcto); solicitud de cambio con 'Responder antes del 25 nov, 17:00' (se cancelo despues); atajos de cita y medicamento (Guardado en el expediente) y 'Proxima cita' en Salud/Resumen; registro de hito en Diario (etiqueta Hito). Regresion OK: Inicio, Calendario, Gastos (50+925+300 = $1275 = Inicio), Mensajes (hora 00:39 legible), chat IA con atajos, paywall (Mensual/Plus 119), Ajustes de Familia.
BUG corregido (solo app): 'Proximo evento' de Inicio mostraba eventos cancelados (dashboard_screen.dart: _activeEvents filtra isEventCancelled; tambien el paso 'Crear el primer evento'). Verificado tras reinstalar APK debug en A55. analyze 0, test 123/123.
Hallazgos BAJOS sin corregir: (1) selector de fecha de solicitud de cambio con encabezado en ingles ('Fri, Nov 20', 'November 2026'): falta locale es en showDatePicker; (2) fecha limite de la solicitud queda ~2 dias antes del dia pedido (27 nov -> 25 nov 17:00), no 24 h antes: calculo en UTC/servidor, revisar; (3) tarjeta 'Balance: Pendiente' en Estado del hogar no muestra la cifra real.
Datos de prueba en familia 8a7e: evento Prueba_parallax_2 cancelado, cita Prueba_cita_pediatra (hoy), medicamento Prueba_paracetamol, hito 'Aprendio a nadar'. A55 queda con sesion google.reviewer.
Pendiente de Cesar: rotar llave Groq del historial.

## Apariencia: temas de color elegibles (2026-11-19, CC, autorizado por Cesar; solo app)
Hecho: 5 paletas (Produccion por defecto, Menos azul, Verde azulado, Coral calido, Azul suave) en claro y oscuro. lib/theme/app_palettes.dart; AppTheme lee la paleta activa de ThemeService (persistida en SharedPreferences 'user_palette_id'); seccion Apariencia en Mi Perfil con lista de paletas con muestra de colores + Claro/Oscuro/Sistema existente. Cambio inmediato, sin reiniciar; themeAnimationDuration 0 con reducir movimiento. Menos azul: azul solo en boton principal y pestana activa (AppTheme.accentLight/Dark). analyze 0, test 128/128 (5 nuevos palette_test). A55 (USB, mismo equipo que Wi-Fi): 5 temas x claro/oscuro en Inicio y Perfil, persistencia tras force-stop (Azul suave claro se conservo), restaurado a Produccion+Oscuro. Capturas ap_*.png.
Notas: Produccion conserva los valores actuales del codigo (difieren levemente del briefing en elevado/texto/tenue/verde/ambar) para no cambiar nada a quien no toque el ajuste. Valores no dados en el briefing (fondos oscuros y superficies de A/B/C, outline) los derive. Colores hardcodeados sueltos en pantallas (Color(0x..)) no cambian con el tema. Sin API, BD, AAB ni push.

## 3 detalles bajos de la auditoria (2026-11-19, CC, solo app; sin API/BD/AAB)
Hecho: (1) selector de fecha en espanol: flutter_localizations + locale es_MX en MaterialApp. (2) fecha limite de solicitud de cambio: swapDeadline calcula 24 h antes de la medianoche LOCAL del dia pedido (27 nov -> 26 nov 00:00) en vez de usar expires_at UTC. (3) tarjeta Balance de Inicio muestra saldo neto real (balanceInsightLabel: 'Debes $1275'). analyze 0, test 132/132 (4 nuevos db_fixes_test; fixture custody_widgets_test con fecha futura). A55 Wi-Fi verificado (db_00..09): selector en espanol, 'Responder antes del 26 nov, 00:00', 'Debes $1275' = Gastos. Solicitud de prueba creada y cancelada en familia 8a7e.
RESUELTO en 'Expiracion de intercambios en hora local' (abajo).

## Expiracion de intercambios en hora local (2026-11-19, CC, autorizado por Cesar)
Hecho: la app envia expires_at (= swapDeadline: 24 h antes de la medianoche local del dia pedido, ISO UTC; no se envia si ya paso); el POST custody/swaps lo acepta (Zod datetime) via apps/api/src/swapExpiry.ts (resolveSwapExpiry): usa el valor si es futuro y <= dia pedido + 48 h; si falta o es invalido conserva el calculo UTC anterior (clientes viejos). analyze 0, test app 133/133 (1 nuevo), test API swap-expiry 5/5, tsc 0 errores.
A55 Wi-Fi (ex_00..08, TZ Hermosillo -7): app 'Responder antes del 27 nov, 00:00' = expires_at en BD 2026-11-27 07:00Z. Antes del deploy el servidor guardaba UTC (26 nov 00:00Z = 25 nov 17:00 local vs 26 nov 00:00 mostrado).
API DESPLEGADA en prod (~17:00, sin migracion). Respaldo: servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_expiracion_20261119_165918.sql.gz (23938 B, gzip OK, 29 tablas). Subido solo dist/server.js + swapExpiry.js. Imagen deploy-api:latest = 754378b0ff05; previa = deploy-api:pre-expiracion-20261119 (fe599a9aec4a); dist previo en ~/coparenting/api/dist.bak-pre-expiracion-20261119. Verif: healthy, 0 reinicios, /health 200 local y publico, 0 errores en logs.
Datos de prueba (2 solicitudes Prueba_expiracion*) borrados de prod. A55 queda con sesion google.reviewer. Sin AAB, sin RevenueCat. Pendiente: rotar llave Groq (Cesar).

## Limpieza de colores del tema (2026-11-19, CC, autorizado por Cesar; solo app)
Hecho: ~990 Color(0x..) escritos a mano en screens/widgets pasados a roles de AppTheme (primary/secondary/tertiary/surface/outline/onSurface*, tintes con alpha), por rama claro/oscuro; categoryPalette e inputs del tema ahora derivan de la paleta. Se dejan fijos los semanticos (rojos de error, morado/rosa/naranja de categorias, WhatsApp). Produccion oscuro con valores exactos del briefing (verde 22C55E, ambar D97706, elevado 252830, texto F9FAFB, tenue 9CA3AF, azul profundo 1D4ED8 via primaryDeep). analyze 0, test 136/136 (3 nuevos palette_colors_test, incl. guardia contra hex a mano). A55 Wi-Fi, 5 temas x claro/oscuro en Inicio, Calendario, Gastos y Mensajes: capturas lc_*; sin colores viejos visibles. Queda: boton principal en Menos azul usa primary (piedra) en FAB de Gastos, no accent; revisar si Cesar lo quiere azul. A55 restaurado a Produccion+Oscuro. Sin API, BD, AAB.

## Boton Registrar Gasto azul en Menos azul (2026-11-19, CC, autorizado; solo app)
Hecho: expenses_screen.dart (FAB 'Registrar Gasto') usa AppTheme.accentLight/accentDark en vez de colorScheme.primary; solo Menos azul define accent distinto (otros temas: accent = primary, sin cambio). analyze 0, test 136/136. A55 (USB, mismo equipo): FAB azul en Menos azul oscuro (ba_02_gastos_menos_azul.png), restaurado a Produccion (ba_03).

## Locks

- Ninguno.

## Haciendo

- Fase 1 HECHO, verificado y API desplegada. Rama main, sin push.
- Libre. CC: separado el ícono de perfil (ahora solo personal: foto, tema, PIN, biometría, contraseña, dispositivos de confianza, notificación de custodia, cerrar sesión, eliminar cuenta — nueva `ProfileScreen`) de los ajustes de familia (invitación, split 50/50, registrar hijo, exportes, check-in — se quedan en `SettingsScreen`), con un menú de 3 puntos nuevo en el Dashboard ("Ajustes de Familia" / "Registrar hijo/a"). Verificado EN VIVO en Samsung Galaxy A55 (capturas de pantalla ADB): ambas pantallas quedan correctamente separadas, sin mezcla. `flutter analyze` 0 issues, `flutter test` 20/20 passing. Commit `6e45d62` ya en `origin/main`. Documentación actualizada (`README.md`, `docs/store-readiness-status.md`). **No se compiló AAB ni se tocó Play Console** — próxima versión espera autorización explícita de Cesar.

## Siguiente

- UX-1 HECHO (commit "Mensajes quinto destino"), verificado en A55: 5 destinos caben, toque >=48dp. S22 no conectado.
- UX-2 CERRADO en codigo (ver "Cierre UX-2" arriba). Falta: verificar en A55/S22 (no conectados en esta sesion).

- Reels v2 aprobados por el usuario (finales); mp4 en `marketing/reels-remotion/out/`.

## Bloqueado / en espera

- Nada bloqueado.

## Decisiones

- 2026-11-14 — Confirmado que `app-release.aab` embebe `proguard.map` automáticamente (API de Play bloquea re-subir `deobfuscationFile` por separado tras commit); actualizado `README.md` y `.gitignore`.

## Plan inspiracion Fase 1 Joi (2026-11-17)

Calendario: encabezado de fecha grande, pildoras por tipo (Custodia/Visita/Entrega/Evento, icono+texto), tarjetas de agenda con tono amable, tarjeta Entrega derivada del cambio de turno. Banda rellena/rayada intacta. Archivos: widgets/activity_pill.dart, models/custody_calendar.dart (eventKind), calendar_screen.dart. analyze 0, test 106/106. A55 por Wi-Fi: j1_00..04. Sin colores/precios/RevenueCat. Sin push, sin AAB.

## Plan inspiracion Fase 2 Wise (2026-11-17)

Gastos: cifra de balance a ancho completo con etiqueta ("Balance del mes: te deben / tu debes / Estas al corriente"), monto por gasto en 22 px y linea de desglose por gasto ("Te deben $X (N%)" / "Debes $X (N%)" / "Liquidado ..."), junto al badge de estado. Solo presentacion: logica de aprobacion y montos intactos. Archivo: screens/expenses_screen.dart. analyze 0, test 106/106. A55 por Wi-Fi: w2_00, w2_02. Sin colores/precios/RevenueCat. Sin push, sin AAB.

## Plan inspiracion Fase 4 - movimiento (2026-11-17, autorizado)
- Hecho: transicion de pagina global (fundido+subida, 320 ms, respeta reducir movimiento), encabezado del Inicio fijo que se compacta al bajar, tarjeta "Primeros pasos N de 4" con anillo de progreso (datos reales) y AuroraGlow moderado en su CTA, escalonado en chips de IA, "Pensando..." con shimmer. Widgets en app_motion.dart y first_steps_card.dart. Sin cambios de color. analyze 0, test 109/109, A55 verificado (m4_01..03, m4_nav.mp4).
- Pendiente: flujo guiado de 4 pantallas (gasto/evento), toast de progreso/badge en notificaciones, morphing button, shared element, parallax; checklist no visible en la cuenta de prueba (4/4 completos, se oculta).

## Fix balance reparto (2026-11-18)
- Hecho: balance/Saldar respetan reparto por gasto (app local + fuente API corregida). API DESPLEGADA en prod (2026-11-18 ~13:35, autorizado por Cesar; sin migracion). Respaldo: servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_balance_20261118_133332.sql.gz (21094 B, gzip OK, 29 tablas). Codigo de 1e56b90 (dist compilado local con tsc, subido a ~/coparenting/api/dist). Imagen deploy-api:latest = cb4ff30f3c13; previa = deploy-api:pre-balance-20261118 (07fbb70922e4); dist previo en ~/coparenting/api/dist.bak-pre-balance-20261118. Verif: health 200 (local y via caddy), GET families/:id/core/expenses/balance 401 sin token, 0 errores 500 en logs, healthy, 0 reinicios. Datos de prueba intactos. Pendiente: Cesar decide sobre liquidacion de 1425 en familia de prueba; luego cierre Fase 4.

## Fase 4 cierre - movimiento (2026-11-18, autorizado)
Hecho (solo app, sin API): flujo guiado de 4 pasos en Registrar gasto (Que se compro / Cuanto y reparto / Para quien y comprobante / Revisa y guarda, barra de progreso, Atras, back por paso, escalonado por paso); MorphingButton (Guardar gasto pasa a circulo con palomita); toast de progreso (Deshacer 5 s del gasto, y 'Prueba gratis: dia X de 7' solo si la suscripcion esta en trialing, conecta con el recordatorio Dia 5); insignia con rebote de mensajes sin leer en la nav (dato real de /chat/unread); dialogo de detalle de gasto que crece desde la tarjeta tocada; parallax horizontal en la tira 'Proximos 7 dias' de Inicio; escalonado en Perfil y Ajustes. Widgets en widgets/app_motion_extras.dart. analyze 0, test 120/120 (6 nuevos phase4b_motion_test). A55 Wi-Fi: capturas m4b_00..07.
No verificado en pantalla: toast de prueba (cuenta no trialing), badge (0 mensajes sin leer), parallax en movimiento, detalle que crece, Perfil/Ajustes escalonado. Pendiente: escalonado en dialogo Nuevo Evento; shared element Hero real entre pantallas; video (screenrecord fallo).
OJO: en la verificacion se guardo sin Deshacer un gasto real 'Prueba_movimiento' $100 en la familia de prueba 8a7e (queda Abierto; balance $1225 -> $1275 aprox).

## Verificacion en pantalla Fase 4 cierre (2026-11-18 ~16:00, A55 Wi-Fi, solo verificacion, sin tocar codigo/API/BD)
VERIFICADO (capturas marketing/store-screenshots/m4b-verif_*): (1) parallax Proximos 7 dias: tira con 3 tarjetas, texto interno se desplaza distinto al de la tarjeta en pleno gesto (01_parallax_antes/durante/despues); para tener >1 hito se crearon por UI 2 eventos de prueba 'Prueba_parallax_1' (20/11) y 'Prueba_parallax_2' (22/11) en familia 8a7e. (2) detalle de gasto crece desde la tarjeta Prueba_movimiento (02_detalle_crece/final; cerrado con Cerrar, gasto intacto). (3) Perfil y Ajustes de Familia con entrada escalonada, extraida de video screenrecord (03_perfil.mp4, 03_ajustes.mp4 + *_escalonado.png). screenrecord SI funciono (requiere MSYS_NO_PATHCONV=1 en Git Bash).
NO VERIFICADO: (4) insignia de mensajes: el S22 no esta en adb (192.168.1.104:42951 rechaza conexion, puerto de depuracion Wi-Fi caducado; no hay otra via autorizada para mandar como google.reviewer) y el Oppo no se uso. Toast 'Prueba gratis: dia X de 7': pendiente, cuenta no trialing.
Para cerrar el punto 4: Cesar reactiva depuracion inalambrica en el S22 (o lo conecta por USB) y se manda 1 mensaje en Chat Familiar sin abrir el chat en A55.
Pendiente de decidir: borrar los 2 eventos Prueba_parallax_* (solo por UI). Sin push, sin AAB. analyze/tests no corridos (sin cambios de codigo).

## Hero real + escalonado Nuevo Evento (2026-11-18, autorizado; solo app)
Hecho: ModuleHeroIcon (widgets/app_motion_extras.dart) con Hero tag 'modulo-<salud|escuela|diario>': el icono de la tarjeta de modulo en Inicio viaja al encabezado de Salud, Escuela y Diario (reemplaza el logo del titulo por el icono del modulo). Dialogo Nuevo Evento (calendar_screen.dart): campos y acciones con staggerAll (misma curva que Perfil/Ajustes; reduce-motion ya respetado por StaggeredEntry). analyze 0, test 121/121 (1 nuevo).
Por que no tarjeta de gasto/evento: su detalle es un dialogo (showGrowDialog); HeroController solo anima PageRoute, no dialogos. Boveda no tiene icono en su barra: sin Hero.
VERIFICADO en A55 (Wi-Fi ADB, install tardo ~25 min por 241 MB): vuelo del icono Escuela/Salud ida y vuelta en video (m4b-hero_modulos.mp4, m4b-hero_02_vuelo.png) y escalonado del dialogo Nuevo Evento (m4b-hero_nuevo_evento.mp4, m4b-hero_07_evento_escalonado.png); no se guardo ningun evento. Observacion: titulo 'CoParenting ...' se corta en Escuela por el icono de 30 px (bajar a 26 si molesta). Diario y Salud: Hero con el mismo componente, no capturados.

## Icono Hero 26 px (2026-11-18, autorizado)
Hecho: ModuleHeroIcon a 26 px/glifo 14 en Salud, Escuela y Diario. analyze 0, test 121/121, A55 (m4b-hero_26px_escuela.png). RESUELTO abajo (titulo 'Escuela').

## Titulo Escuela (2026-11-18 19:55, autorizado por Cesar)
Hecho: school_screen.dart, titulo del AppBar 'CoParenting MX' -> 'Escuela' (icono 26 px, fuente 16). analyze 0, test 121/121, APK debug por USB en A55. Verificado: 'Escuela' completo (m4b-hero_esc_01_escuela.png). Salud: 'Salud' completo (m4b-hero_esc_02_salud.png). DIARIO se cortaba: RESUELTO abajo (titulo Diario).

## Titulo Diario (2026-11-18 20:45, autorizado por Cesar)
Hecho: diary_screen.dart, titulo del AppBar pasa de 'Diario familiar'/'Recuerdos de la familia' a 'Diario' (icono 26 px, fuente 16). analyze 0, test 121/121, APK debug por USB en A55. Verificado: 'Diario' completo (m4b-hero_diario_01.png); Escuela y Salud siguen completos (diario_02/03). Sin API, BD, push ni AAB. Pendiente: nada de este tema.

## Insignia en vivo + hora en Mensajes (2026-11-18 21:30, autorizado por Cesar; solo app)
Hecho: main_screen.dart sondea /chat/unread cada 20 s solo con la app en primer plano y al reanudar; messages_screen.dart muestra hora local legible (HH:mm / Ayer / dd/mm). analyze 0, test 122/122 (1 nuevo). A55 en Inicio sin cambiar de pestana: insignia 1 -> 2 y metrica 2 sola (m4b-badge_live_a55_00_inicio, _01_despues); lista Mensajes '21:27' (_02_lista_hora). A38 con APK debug nuevo, sesion google.reviewer.
Pendiente: push del servidor al llegar mensaje de chat (hoy no existe en POST /families/:id/chat) para refresco inmediato sin sondeo; requiere cambio de API. Quedan 2 mensajes de prueba sin leer en 8a7e.

## Push de chat (2026-11-18 21:50, autorizado)
Codigo de push en servidor y app, API desplegada (respaldo pre_deploy_push-insignia_20261118_214447, imagen previa pre-push-insignia-20261118). NO opera: prod no tiene credencial Firebase (service-account.json) y sendFcmNotification omite todo push (tambien gastos/eventos). Insignia sigue por sondeo 20 s (~6 s medido en A55). Pendiente Cesar: proveer cuenta de servicio Firebase al contenedor (GOOGLE_APPLICATION_CREDENTIALS o /app/service-account.json); luego re-verificar y quitar sondeo.

## Push FCM EN VIVO (2026-11-18 23:42, CC, autorizado por Cesar)
Llave de servicio Firebase montada: servidor-ubuntu ~/coparenting/api/service-account.json (chmod 600, solo lectura en contenedor como /app/service-account.json, GOOGLE_APPLICATION_CREDENTIALS en ~/coparenting/deploy/docker-compose.yml; respaldo docker-compose.yml.bak-pre-fcm-20261118). Contenido nunca impreso ni en git.
Bug hallado y corregido en server.ts: payload FCM invalido (android.notification.priority -> notification_priority PRIORITY_HIGH) y autolimpieza de token ante cualquier INVALID_ARGUMENT (ahora solo si menciona 'registration token'). API redesplegada solo con dist (sin migracion, sin BD); previa deploy-api:pre-fcmfix-20261118, dist.bak-pre-fcmfix-20261118. Verif: healthy, /health 200 local y via caddy.
Verificado A38 (google.reviewer) -> A55 en Inicio: [FCM] en logcat y insignia al instante (<1 s). Capturas m4b-push_*. Sondeo de 20 s ELIMINADO de main_screen.dart (queda refresco al abrir, al reanudar y al llegar push). analyze 0, test 122/122.
Notas: el primer intento borro el token FCM del A55 (bug); se re-registro al abrir la app. La metrica 'Mensajes sin leer' de Inicio se actualiza con su refresco de 15 s (la insignia es inmediata). Quedan mensajes de prueba sin leer en 8a7e.

## Deploy API auditoria (2026-11-19 ~05:40, CC, autorizado por Cesar; codigo de 3cbd350)
Respaldo: servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_auditoria_20261119_053948.sql.gz (23032 B, gzip OK, 29 tablas). Migracion 025 aplicada a mano via psql en transaccion y registrada en _schema_migrations (events.event_type + CHECK verificados). dist compilado local con tsc (0 errores) y subido solo dist (+025 en src/migrations). Imagen deploy-api:latest = fe599a9aec4a; previa = deploy-api:pre-auditoria-20261119 (79a858a5830b); dist previo = dist.bak-pre-auditoria-20261119.
Verif: healthy, 0 reinicios, /health 200 local (:8080) y publico/Caddy, swap respond/custody/events 401 sin token, 0 errores 5xx.
Confirmado en prod (familia de prueba 8a7e, datos restaurados/borrados): aceptar intercambio = 200 'accepted' y crea evento 'entrega' (antes 500); GET custody resuelve today_turno en alternating_weeks y en custom con config.cycle; POST events type 'visita' se acepta y GET core/events lo devuelve como type.
Pendiente: nada de este tema (falta rotar llave Groq).

## Barra pildora: verificacion de paletas y ancho (2026-11-21, CC)
Hecho: main_screen.dart usa LayoutBuilder; 5 destinos del mismo ancho, boton central en el hueco entre 2.o y 3.o. Paletas secundarias (claro/oscuro) OK sin tocar tokens. Capturas docs/nav2/nav2_antes_* / nav2_despues_*. analyze 0, test verde. Solo local, sin push.
Pendiente: nada de este tema.
