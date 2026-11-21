# Auditoria CoParenting MX - 2026-11-20 (CC)

Alcance cubierto: revision estatica de manifest/gradle, secretos en git, API (auth, IDOR, webhook, subidas), dependencias, analyze/tests, captura de Inicio en A55. NO cubierto: recorrido completo pantalla por pantalla en A55 (solo Inicio), RLS/permisos de BD (sin acceso de lectura usado), APK release/R8, escaner de secretos dedicado (se uso git grep con patrones).

## Corregido (commit local, sin desplegar)
- P1 android:allowBackup activo por defecto (confirmado en el A55: flags ALLOW_BACKUP). Ahora false. Test: test/audit_hardening_test.dart. Requiere nuevo build para tener efecto.
- P1 npm audit: zod (alto, DoS por memoria) y fast-uri (moderado) -> npm audit fix en apps/api/package-lock.json; 0 vulnerabilidades. tsc OK, swap-expiry 5/5.
- P2 token FCM se imprimia completo en logs (notification_service.dart:191). Ahora solo ok/null.

## Propuestas (requieren decision o despliegue)
- P1 Build debug firmado con la llave de release (android/app/build.gradle.kts, buildTypes.debug). Un APK debug (DEBUGGABLE) circulando tiene la identidad de produccion. Propuesta: firma debug propia y agregar su SHA-256 a Google Sign-In/assetlinks.
- P1 JWT 30 dias sin revocacion: requireAuth (server.ts:3660) solo verifica firma; cambiar contrasena o quitar dispositivo no invalida tokens. Propuesta: claim de version (token_version en users) o consultar user_devices.
- P2 GET /auth/device-challenges/:id/status (server.ts:376) emite un token nuevo en cada consulta mientras el reto este 'approved'. Propuesta: marcar 'consumed' tras la primera entrega; rate limit propio.
- P2 Token por query string en /files/:id/download (server.ts:3664): queda en logs de proxy. Propuesta: URL firmada de corta vida.
- P2 Subidas: tipo MIME lo declara el cliente (image/* incluye svg). Mitigado por content-disposition attachment + helmet. Propuesta: validar magic bytes y excluir svg.
- P2 Webhook RevenueCat (server.ts:2531): sin control de orden/idempotencia por event id ni event_timestamp_ms; un evento viejo reentregado puede pisar el estado nuevo. Auth con timingSafeEqual correcta.
- P2 Historial git contiene la llave Groq vieja (d352105, ya rotada) - sin accion. google-services.json esta versionado: confirmar que la API key de Firebase tiene restriccion por paquete+SHA en Google Cloud. La llave publica de RevenueCat (goog_) en purchases_service.dart es publica por diseno.
- P2 UI Inicio (aud_00_inicio.png): importes sin separador de miles ($1275), etiqueta de familia truncada ('Familia ...') junto a la pildora Plus.
- P2 Paquetes Flutter: 94 con versiones nuevas incompatibles; revisar con flutter pub outdated.

## Sin hallazgos
Autorizacion por familia: las consultas por id llevan family_id y requireActiveMember; premium/limites de IA se calculan en servidor desde subscriptions. Cabeceras helmet y HSTS presentes; assetlinks.json publicado; sin cleartext (sin networkSecurityConfig, target 36).

# FASE 2 (CC, 2026-11-20 noche)

Cobertura: recorrido en A55 (USB RZCXB1WK7MR; sesion google.reviewer, familia Mateo y Sofia) de Inicio, Calendario (Horario/Visitas/Cambios, chips por hijo, Nuevo evento, menu: Vacaciones y festivos, Bitacora con PDF, Solicitar cambio, Cambiar regimen), Gastos (balance, categoria, filtros, detalle, Registrar/Sugerir, Saldar solo dialogo cancelado), IA (Ver planes, chips sintoma/cita/medicamento), Mensajes y Chat (modos, revision de tono con texto hostil, sin enviar), Mi Perfil (apariencia, PIN, cambiar contrasena, dispositivos, eliminar cuenta y cerrar sesion solo dialogos cancelados), Salud (5 pestanas, ficha emergencia), Boveda/Documentos legales, Diario, Escuela, Tareas, Ajustes de familia, Reportes PDF. Capturas aud2_* en marketing/store-screenshots/ (ignoradas por git). No confirmadas por seguridad: Aprobar/Rechazar/Liquidar/Solicitar comprobante, guardar eventos/tareas/registros, Invitar, cerrar sesion, eliminar cuenta. NO cubierto (bloqueo y desbloqueo): login/registro/onboarding (requieren cerrar sesion y perder la sesion de pruebas; Cesar debe autorizar o dar credenciales), Compartir ficha, camara/galeria del Diario (requieren interaccion manual del sistema). Tampoco se pudo correr las suites de auditoria del API: Postgres en :5433 no esta levantado.

## Herramientas
- gitleaks 8.30.1 (ya instalada via scoop) sobre las 268 commits del historial: 8 coincidencias, todas falsos positivos o publicas por diseno (API key de google-services.json, texto en STATE.md, .idea). gitleaks NO detecto una llave Groq (gsk_) vieja en apps/api/promptfooconfig.yaml y test/red-teaming.audit.test.ts de varios commits (sufijo nfBo); hallada con git grep sobre todo el historial. Ya no esta en HEAD y una llamada de prueba devuelve 401 (revocada). Sin accion.
- No se instalo ninguna otra herramienta (flutter analyze, npm audit y gitleaks cubren lo necesario, sin gastar cuota). Propuesta: gitleaks como hook pre-commit; MobSF/apkleaks sobre el APK release cuando Cesar lo pida.

## Verificacion de fase 1
APK debug compilado con el fix e instalado en A55: pkgFlags = DEBUGGABLE HAS_CODE ALLOW_CLEAR_USER_DATA (sin ALLOW_BACKUP; antes lo tenia). npm audit fix registrado, sin desplegar.

## RLS y permisos de BD (produccion, solo lectura)
- Roles: unico rol `coparenting` = SUPERUSER, CREATEDB, CREATEROLE, BYPASSRLS, LOGIN, dueno de las 29 tablas y de la base. El API se conecta con ese rol.
- RLS desactivado en las 29 tablas, 0 politicas: agreement_requests, audit_entries, chat_messages, child_growth_metrics, children, custody_arrangements, custody_change_requests, custody_checkins, custody_holiday_periods, custody_swap_requests, device_auth_challenges, diary_posts, events, expenses, families, family_files, family_invites, family_members, family_tasks, legal_documents, medical_allergies, medical_records, medical_vaccines, privacy_requests, school_announcements, subscriptions, user_devices, users, _schema_migrations. Con BYPASSRLS activarlo tampoco ayudaria sin cambiar de rol. El aislamiento depende 100% del codigo del API (family_id + requireActiveMember).
- Sin grants a PUBLIC en tablas. Esquema public: USAGE/CREATE solo del dueno.
- Red: Postgres sin puerto publicado en el host, solo red interna Docker; pg_hba trust solo local/loopback, el resto scram-sha-256; ssl=off (aceptable en red interna); ufw activo.
- Columnas sensibles: users.password_hash, users.fcm_token, user_devices.fcm_token, custody_swap_requests.agreement_hash.

## Hallazgos nuevos
- P1-1 El API conecta como superusuario con BYPASSRLS. Una inyeccion SQL o un bug de aislamiento daria control total (leer o borrar todas las familias, ejecucion en el servidor de BD). Evidencia: consulta a pg_roles. Correccion propuesta (NO aplicada; requiere decision y despliegue): rol `coparenting_app` sin superuser ni bypassrls, solo SELECT/INSERT/UPDATE/DELETE en las tablas necesarias; rol `coparenting_migrator` para migrate.js; despues RLS por family_id como defensa en profundidad. Por fases y con respaldo previo.
- P1-2 Recuperar contrasena no hace nada: POST /auth/password-reset (server.ts:593) solo valida el correo y responde accepted:true, y la app dice 'Te enviamos instrucciones de recuperacion' (login_screen.dart:258). Un usuario bloqueado nunca recibe nada. Propuesta: enviar token por correo (SMTP Hostinger) con expiracion y un solo uso, o reemplazar por 'Escribe a soporte'. Decision de producto, no aplicada.
- P2-1 Tiles 'Balance' e 'Hijos' de Estado del hogar parecian tarjetas pero no hacian nada (dashboard_screen.dart _buildInsightRow). CORREGIDO: Balance abre Gastos, Hijos abre Ajustes de Familia. Verificado en A55 (aud2_99_fix_tile_balance, aud2_99_fix_tile_hijos). Test en test/audit_hardening_test.dart.
- P2-2 No existe edicion de hijo/a (ni PATCH /children ni pantalla): 'Edad sin registrar' y 'Fecha de nacimiento: No registrada' no se pueden cambiar (aud2_96_hijo_mateo, aud2_98_tile_hijos). Propuesta: PATCH /families/:id/children/:childId con Zod y boton Editar en la ficha.
- P2-3 Centro de actividad muestra 4 entradas identicas 'Novedad familiar / realizo una actualizacion familiar' sin detalle (aud2_39). Propuesta: texto especifico por tipo de accion.
- P2-4 'Boveda Legal' en Inicio abre 'Centro Familiar' con 4 tarjetas (aud2_76_boveda_hub). Propuesta: abrir directo los documentos legales o renombrar.
- P2-5 'Ver planes' en IA abre el paywall 'COMIENZA GRATIS' aunque la cuenta ya es Familiar Plus IA activa (aud2_52). Propuesta: 'Administrar plan' si hay suscripcion activa.
- P2-6 Contrasena minima de 6 caracteres. Propuesta: 8+.
- P2-7 'Subir comprobante' solo lista gastos pagados por el usuario; si los pendientes los pago el otro dice 'Todos tus gastos ya tienen comprobante' aunque haya 3 con 'Falta' (expense_receipt_actions.dart:64, aud2_49). Propuesta: 'No tienes gastos tuyos sin comprobante'.
- P2-8 Dispositivos de confianza vacio con sesion activa (aud2_13): el inicio de sesion no registra el equipo.
- Nota: dos veces el foco paso a otra app de Cesar (Diseñador de hogar) porque mi tecla Atras de adb salio de la app en el nivel raiz; no es un fallo de CoParenting.
- Sin hallazgo: Bitacora PDF, reportes de gastos y expediente, revision de tono ('Confrontativo - Medio' + hallazgos), validacion del formulario de gasto, saldos coherentes (50+925+300=1275), todas las pestanas, chips y menus probados responden.
- Efecto colateral de mis pruebas: ninguno en datos (cancele todos los dialogos). Restauré el tema Producción/Claro; queda un borrador local 'Eres un ie' en el campo del chat.

## Tests
flutter analyze 0 problemas; flutter test 153/153. API sin cambios de codigo en esta fase; suites de auditoria del API no corridas (Postgres :5433 no levantado).
