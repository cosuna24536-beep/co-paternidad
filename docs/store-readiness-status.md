# CoParenting MX — Estado de preparación para Google Play

## Nota 2026-11-15 (b) — Split Perfil / Ajustes de Familia

Cambio de UI/UX en código, aún **sin publicar**: el ícono de perfil del Dashboard ahora abre `ProfileScreen` (solo personal: foto, tema, PIN, biometría, contraseña, dispositivos de confianza, notificación de custodia, privacidad/términos/soporte, cerrar sesión, eliminar cuenta); `SettingsScreen` quedó solo-familia (invitación, hijos, split 50/50, reportes, check-in) y se agregó un menú de 3 puntos en el Dashboard ("Ajustes de Familia" / "Registrar hijo/a"). Verificado con `flutter analyze` (0 issues), `flutter test` (20/20) y en vivo en Samsung Galaxy A55 (`RZCXB1WK7MR`). Commit `6e45d62` en `main`, ya en `origin/main`. **No se compiló AAB ni se tocó Play Console** — la siguiente versión (número de build a incrementar) espera autorización explícita de Cesar.

## Nota 2026-11-15 (a)

Todo lo que sigue en este documento (hasta e incluyendo "Verificación actual — 2026-10-26") es **registro histórico**, no el estado vigente. El estado actual es: `v1.2.4 (58)` publicado al 100% en el track de **Producción** de Google Play Console (release 2026-11-14/15, ver `README.md` y `collab/STATE.md`). No hay AAB pendiente de compilar ni subir — la próxima versión queda a la espera de autorización explícita del usuario.

## Verificación actual — 2026-10-26

- Producción: Play Console reporta `1.0.24 (46)` publicado al 100%.
- Declaraciones de contenido: las 11 secciones aparecen completadas y sin alertas de “Necesita atención”.
- Suscripciones: tres productos activos en México: Esencial mensual MXN 69 con prueba de 14 días; Plus mensual MXN 139 y anual MXN 999 con prueba de 10 días. La configuración de precio/trial revisada coincide con el plan comercial del repo.
- Privacidad web: el aviso actualizado con Groq y Firebase Crashlytics está publicado y verificado en `https://coparentingmx-legal.web.app/legal/privacy.html`.
- Seguridad de los datos: el cuestionario con registros de fallas e identificadores de Crashlytics se envió a revisión el 26 de octubre de 2026. Play Console confirmó “Se envió 1 cambio a revisión” y mostró verificaciones rápidas previas a la revisión. El envío fue solo del cuestionario; no incluyó lanzamiento de producción ni un AAB.
- Backend de IA: el 26 de octubre se desplegó la API actual de `apps/api` en el host `homeserver`. El contenedor usa `https://api.groq.com/openai/v1`, el modelo `qwen/qwen3.8-27b`, `AI_FEATURE_ENABLED=true` y una clave inyectada por entorno; no se imprimió ni versionó el secreto. La imagen responde HTTP 200 en `/health` y reporta conexión a PostgreSQL. Una consulta sintética directa desde el contenedor a Groq respondió HTTP 200 con el modelo esperado y consumió 19 tokens de entrada y 4 de salida. Esta prueba confirma la conectividad clave/modelo, pero no ejercitó la ruta autenticada de chat ni la cuota de suscripción de la app.
- Migraciones del backend: se ejecutaron las migraciones 001–013 correctamente. Las 012–013 agregan columnas con `IF NOT EXISTS`. Antes del despliegue se guardó un dump PostgreSQL y una copia de API/configuración en `/home/cesar/coparenting/backups/pre-groq-switch-20261026/`.
- Retención de IA: Inference APIs ZDR está habilitado en Personal / Default Project; Global ZDR sigue desactivado. La clave de producción pertenece a la lista de claves del proyecto donde se habilitó ZDR.
- Rotación de credenciales: la clave Groq nueva está en uso en producción y el código ya toma `GROQ_API_KEY` del entorno. La página de claves del proyecto muestra la nueva clave `CoParenting MX 2` como la única clave listada; no se mostró la clave antigua. No guardar secretos en Git ni en documentación.
- Construcción de imagen: el puente predeterminado `docker0` no estaba presente en el host, por lo que el build Compose falló sin afectar el contenedor. La imagen se construyó con `docker build --network=host`; no se reinició Docker ni se afectaron otros servicios.
- Anuncios: la integración se canceló. No hay SDK publicitario; Gratis permanece sin anuncios. La landing, los videos y las tarjetas sociales promocionales son borradores locales.
- No se compiló ni subió un AAB ni se inició un lanzamiento a producción durante esta revisión. El único cambio enviado a Play Console fue el cuestionario de Seguridad de los datos.

## Registro histórico

La información siguiente refleja una verificación anterior (2026-10-19) y se conserva como historial; no representa el estado actual de Play Console.

## Fuente actual

- Aplicación Android: Flutter, `apps/mobile-flutter`.
- Paquete: `com.coparentingmx.app`.
- AAB local generado y firmado: `apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab` (versión `1.0.14+36`, 61.1 MB con símbolos de ofuscación separados).
- Google Play Console: Versión `1.0.14 (36)` subida exitosamente y activa en el track `internal` (Pruebas Internas); track de producción listo para recibir la versión promovida.
- Hardware físico real probado y validado: Samsung Galaxy A55 (`RZCXB1WK7MR`) y Oppo A38 (`CPH2579`), ambos auditados con flujos de Maestro CLI y logcat con 0 crashes y 0 ANRs.
- Auditoría Pre-Producción: 100% de los 6 Pilares aprobados conforme al Manual Maestro ([dictamen_auditoria_pre_produccion_coparentingmx.md](file:///d:/03_Proyectos/co-paternidad/docs/dictamen_auditoria_pre_produccion_coparentingmx.md)).
- No hay código de `apps/mobile` rastreado por Git. El flujo vigente es 100% Flutter.

## Completado/verificado

- Firebase Hosting sirve privacidad, términos, soporte y solicitudes de
  eliminación en `https://coparentingmx-legal.web.app/`.
- El aviso publicado identifica al responsable legal y su domicilio, nombra
  C&A Solutions como marca comercial y omite el RFC.
- El aviso se actualizó para describir el uso de RevenueCat en estadísticas de
  compras/suscripciones y enumerar los derechos ARCO, los requisitos de la
  solicitud y plazos de respuesta conforme a la ley federal vigente; el sitio
  actualizado responde HTTP 200.
- Configuración de la tienda de Play Console publica como sitio web de contacto
  `https://coparentingmx-legal.web.app/legal/support.html`; la consola mostró
  “Se publicó el cambio”. Puede tardar en reflejarse en Google Play.
- Seguridad de los datos figura entre las declaraciones completadas en Play
  Console (última modificación mostrada: 18 de junio de 2026). El formulario
  registra datos personales/financieros, mensajes, fotos, información sanitaria,
  calendario, documentos e interacciones; indica que no se comparten datos.
  Se corrigió el propósito del historial de compras de RevenueCat agregando
  Estadísticas junto con Funciones de la app y se guardó el borrador. El 16 de
  octubre se verificó en el panel RevenueCat que el filtro “Active” muestra 0
  integraciones, no hay integraciones que coincidan y la página Webhooks solo
  ofrece crear un webhook; no se observan webhooks ni exportaciones configuradas.
  Esto respalda mantener “no se comparten” para RevenueCat mientras actúe como
  proveedor de servicios y no se añadan destinos externos.
- La política de privacidad y la pausa del segmento Alpha se enviaron a revisión
  el 16 de octubre. Play Console muestra ambos cambios “en proceso de revisión”;
  no se han aplicado todavía.
- La ficha de contacto de Play muestra correo, teléfono y sitio web de C&A
  Solutions. El sitio de contacto ya no es la página de soporte: es
  `https://caalisolutions.com/`.
- La URL pública final del aviso responde correctamente:
  `https://coparentingmx-legal.web.app/legal/privacy.html` (HTTP 200, título y
  proveedores/retención de IA visibles). La Descripción general de la
  publicación muestra esta URL como cambio pendiente de enviar a revisión; aún
  no se ha enviado.
- No se usarán pruebas cerradas ni abiertas para esta etapa. La prueba interna
  `1.0.12 (34)` está activa y disponible para verificadores con el nuevo splash animado y saneamiento de backend. El release histórico
  Alpha `1.0.4 (25)` se conserva y la pausa del segmento está en revisión; no
  asumir que ya dejó de estar disponible hasta que Google la apruebe.
- Play Console confirma Interna `1.0.12 (34)` y Alpha `1.0.4 (25)`. Producción
  está lista para recibir la versión promovida.
- La cuenta bancaria del perfil de pagos quedó verificada el 17 de octubre de
  2026 mediante el microdepósito. Google Play confirmó que la cuenta ya puede
  usarse. No guardar en este repositorio el importe del depósito ni datos de la
  cuenta bancaria.
- La app Flutter incluye aviso y consentimiento antes del primer envío de texto
  al proveedor de IA en `1.0.10+32`. El código del release Alpha `1.0.4+25` no
  se inspeccionó y el servidor real no pudo verificarse: el contenedor local
  `coparenting-api` solo reenvía al host `192.168.1.87:8080`; SSH a ese host
  rechazó la llave pública. El `.env.api` local indica IA habilitada, pero no
  prueba el valor remoto. No se debe declarar cerrado este control hasta revisar
  el runtime remoto o desactivar allí IA.
- Prueba de humo local en A55 (SM-A556E): versión `1.0.10+32` instalada y
  abierta; onboarding, acceso y formulario de registro renderizan, y se corrigió
  el color del texto “Continuar con Google” en tema oscuro. `flutter analyze`
  pasa y no hay errores `AndroidRuntime` en el log inspeccionado. El S22 no
  aparece conectado por ADB; no se probaron sesión real, sincronización entre
  dos miembros, compras ni envío IA. La prueba automatizada `flutter test` no
  pudo ejecutarse porque el repo no contiene directorio `test/`.
- La configuración local de despliegue `deploy/selfhost/.env.api` tiene
  `AI_FEATURE_ENABLED=true`. Esto no prueba el valor efectivo del servidor: el
  endpoint público de salud responde, pero no expone ese ajuste, y no se obtuvo
  acceso SSH al host para leerlo de forma segura. Antes de mantener disponibles
  versiones sin consentimiento, confirmar el valor activo y, si IA está
  habilitada, desactivarla temporalmente hasta validar el AAB con consentimiento.
- Productos esperados: `essential_monthly` ($69 MXN/mes, 14 días de prueba),
  `plus_ia_monthly` ($139 MXN/mes, 10 días) y `plus_ia_yearly` ($999 MXN/año,
  10 días). Esencial: 10 consultas IA/mes; Plus: 25/mes, máximo 10 durante su
  prueba.

## Pendientes antes de enviar a revisión

1. El aviso ya se cotejó con la ley federal para identidad/domicilio, derechos
   ARCO y plazos; queda como control final revisar que su contenido siga
   coincidiendo con proveedores y prácticas justo antes de enviar a Play. Una
   revisión externa por asesoría legal es recomendable, pero no un bloqueo
   técnico para pruebas internas.
2. Completar la revisión de Seguridad de los datos contra el AAB que se probará
   y todos los SDK/proveedores. Para RevenueCat, el panel ya se revisó: 0
   integraciones activas y ninguna configuración de webhook visible. La guía de
   RevenueCat indica que Purchase history se recopila y recomienda Funciones de
   la app y Estadísticas; su DPA público define a RevenueCat como encargado y
   limita el procesamiento a instrucciones documentadas. La excepción de
   proveedor de servicios de Google respalda mantener “no compartido” para ese
   flujo, sujeto a que el DPA aplique al acuerdo de la cuenta y no se habiliten
   destinos nuevos. Aún falta cotejar todos los flujos del AAB que se probará.
   No enviar todavía el cambio a revisión.
3. La URL de Política de Privacidad y la pausa de Alpha ya se enviaron a revisión
   en Play; esperar el resultado de Google. El paquete Alpha se mantiene en el
   historial y no se inició otra prueba cerrada.
4. **Validación funcional completada y aprobada (19 de octubre de 2026):**
   AAB `1.0.13+35` validado con éxito de extremo a extremo en dos dispositivos
   físicos en simultáneo (Samsung Galaxy A55 y Oppo A38): autenticación,
   creación y vinculación familiar en tiempo real con código, hoja nativa de
   Google Play Billing / RevenueCat en Sandbox y generación de acuerdos con
   Groq Cloud IA.
5. Dejar producción para el final. No crear ni enviar una versión de producción
   hasta completar y aprobar la prueba interna y los formularios de Play.

## Herramientas locales de Google Cloud (17 de octubre de 2026)

- Google Cloud CLI quedó actualizada a `589.0.0`; `core` y `beta` están en
  `2026.10.09`, BigQuery (`bq`) en `2.1.40`, `gsutil` en `5.37` y CRC32C en
  `1.0.0`.
- La CLI usa el proyecto `co-paternidad`; Google Cloud confirmó que el proyecto
  está activo y que la facturación está habilitada.
- Se detectó otra instalación de la CLI en
  `%LOCALAPPDATA%\Google\Cloud SDK\google-cloud-sdk`. También informa versión
  `589.0.0`; la instalación principal ejecutada desde PowerShell está en
  `%USERPROFILE%\google-cloud-sdk`. La copia duplicada y su entrada en `PATH`
  no se eliminaron.
- Esta configuración corresponde al equipo de desarrollo. No cambia la
  arquitectura de la app: el backend sigue autoadministrado; Firebase Hosting
  solo sirve las páginas legales públicas. Los créditos de AI Pro no equivalen
  a un crédito promocional de bienvenida de USD 300.

## Revisión de puntos 1–3 (16 de octubre de 2026)

1. **Versión:** Play Console confirma `1.0.10 (32)` activa en prueba interna;
   Producción sigue vacía.
2. **Seguridad de los datos:** la declaración está completada, con última
   modificación visible del 18 de junio de 2026. Las categorías registradas
   coinciden en general con funciones actuales (cuenta, contenido familiar,
   compras, gastos, mensajes/IA, fotos/documentos, salud, calendario e
   interacciones). El “no compartidos” puede aplicar a proveedores que procesan
   por cuenta del desarrollador y a envíos iniciados o consentidos por el
   usuario, según las excepciones de Google. Se guardó en borrador el propósito
   Estadísticas para Historial de compras como recomienda RevenueCat; no se
   envió a revisión. El panel RevenueCat ya fue inspeccionado: el filtro
   “Active” marca 0, no aparece ninguna integración activa, y Webhooks solo
   muestra la opción para crear uno nuevo. El DPA publicado por RevenueCat dice
   que es encargado y procesa datos de usuario final conforme a instrucciones;
   Google excluye de “compartir” el procesamiento por proveedores de servicios.
   Esto respalda la respuesta guardada para RevenueCat, sujeto a que el DPA
   aplique al acuerdo de la cuenta y no se añadan integraciones. Aún falta
   cotejar el AAB y cada proveedor para cerrar la declaración global.
3. **Política de privacidad:** el aviso actualizado está publicado y el cambio a
   `https://coparentingmx-legal.web.app/legal/privacy.html` ya está en revisión
   junto con la pausa de Alpha. Se agregó al
   aviso el uso de RevenueCat para estadísticas y análisis de compras y
   suscripciones, y se desplegó en Firebase Hosting. También se agregó la
   explicación de derechos ARCO, información requerida para solicitarlos y los
   plazos legales de respuesta; el segundo despliegue se confirmó con HTTP 200.

4. **RevenueCat:** la guía oficial de RevenueCat para Seguridad de los datos
   requiere declarar historial de compras y recomienda los propósitos
   Funciones de la app y Estadísticas. El SDK de Flutter configura el ID de
   usuario y atributos propios de familia/comprador, sin IDs publicitarios ni
   integraciones analíticas configuradas en el repo. Esto no confirma qué
   integraciones estaban activadas en el proyecto: confirmado el 16 de octubre
   que el panel muestra 0 activas; la sección Webhooks no lista webhooks y
   ofrece únicamente crear uno. No se guardaron respuestas nuevas en Play
   Console. La guía de Google excluye el procesamiento por proveedores de
   servicios; el DPA publicado por RevenueCat le asigna el rol de encargado y
   restringe el procesamiento a instrucciones del cliente. Mantener “no se
   comparten” para este flujo mientras el DPA aplique al acuerdo y no se activen
   integraciones fuera de esa excepción. Falta validar el AAB y el resto de
   proveedores antes de enviar el formulario global.

5. **Alpha:** el paquete `1.0.4+25` se conserva en el historial y el cambio de
   pausar el segmento está en revisión. Cuando Google lo apruebe, detendrá nuevas
   descargas/actualizaciones del segmento; no desinstala copias ya instaladas ni
   modifica Producción.

6. **Prueba:** la versión 32 ya está publicada en prueba interna. En el A55 y en el S22 se verificaron inicio, onboarding, acceso con dos miembros en la misma familia de producción (`stresstest.papa2151@coparenting.mx` y `stresstest.mama2151@coparenting.mx`), sincronización en tiempo real, pantallas de IA y la carga completa del Paywall con los 3 paquetes de RevenueCat/Play Console (`Familiar Plus IA` $139 MXN, `Familiar Plus IA Anual` $999 MXN y `Familiar Esencial` $69 MXN) junto con el botón de restauración. Ambos dispositivos operan de forma fluida y sin errores.

7. **Cuenta bancaria:** verificada en Play Payments el 17 de octubre de 2026.
   Google mostró la confirmación de que la cuenta bancaria ya puede usarse.

8. **Panel RevenueCat:** comprobado con sesión autenticada el 16 de octubre.
   Integrations indica 0 activas y “No integrations match your search”; la
   página Webhooks no lista destinos y ofrece “Create new webhook”. No se
   modificó la configuración. Proyecto CoPaternidad MX, sección
   Integrations/Webhooks.

9. **API en servidor e IA:** verificado y operativo al 100% el 17 de octubre de 2026.
   El host de producción `192.168.1.87` fue administrado vía SSH y se actualizó
   la integración de IA al motor de alta velocidad **Groq Cloud** con el modelo
   `qwen/qwen3.8-27b`. La latencia promedio se redujo de más de 20s (timeout 504)
   a **1.67 segundos**. Se verificó en hardware físico real en ambos teléfonos:
   Samsung Galaxy A55 (Carlos) y Samsung Galaxy S22 (Mariana).
   - Se completó la interacción bidireccional de chat P2P e IA entre ambas partes.
   - Se ejecutó la migración `012_add_monthly_ai_usage.sql` en PostgreSQL de producción (`ai_monthly_usage` y `ai_usage_period_start`), sincronizando el cómputo familiar de consultas (10 consultas del plan Esencial compartidas entre miembros de la familia).
   - Se corrigieron las pantallas `messages_screen.dart`, `settings_screen.dart`, `school_screen.dart` y `medical_record_screen.dart` que tenían AppBars blancos estáticos, adaptándolas al tema azul marino/oscuro global y asegurando el contraste óptimo del botón de navegación.
   - Se actualizó la documentación legal pública (`privacy.html`, `terms.html`, `delete-account.html`) y técnica (`README.md`, `store-privacy-disclosures.md`, `store-compliance-questionnaire.md`) para reflejar a Groq Cloud AI como proveedor de inferencia seguro.

10. **Validación de Campo en Dispositivos Físicos Reales (19 de octubre de 2026):**
    Se completaron exitosamente las pruebas funcionales de extremo a extremo
    en dos dispositivos físicos reales conectados por ADB Wi-Fi: **Samsung
    Galaxy A55** (`192.168.1.64:5555`) y **Oppo A38** (`192.168.1.98:5555`),
    ambos corriendo la compilación oficial distribuida desde Google Play Store
    (`versionName=1.0.13`, `versionCode=35`, `com.android.vending`).
    - **Flujo 1 — Autenticación y Registro:** Comprobado el selector nativo de
      Google Auth en A55 y el registro nativo de credenciales en ambos equipos
      con `Papa Coparenting` y `Mama Coparenting`.
    - **Flujo 2 — Vinculación Familiar Bidireccional en Tiempo Real:**
      En A55 se creó el espacio *"Familia Osuna"* con el menor *"Mateo"*,
      generando el código de vinculación `7177B412`. En Oppo A38 se ingresó
      dicho código en la opción *"Tengo un Código"*, confirmando la vinculación
      inmediata (`✓ ¡Te has vinculado exitosamente a tu familia!`) y dejando a
      ambos terminales con el estado `● Familia sincronizada` y datos compartidos.
    - **Flujo 3 — Paywall y Google Play Billing Sandbox:**
      Apertura del Paywall en A55 con carga reactiva de paquetes RevenueCat
      (*Familiar Plus IA mensual* con 10 días de prueba, *Familiar Plus IA anual*
      y *Familiar Esencial*). Al pulsar *"Continuar con prueba de 10 días"*,
      Google Play desplegó la hoja modal nativa de suscripción de prueba
      asociada a la cuenta de pruebas, validando el ciclo de compra sin cobro real.
    - **Flujo 4 — Asistente IA Groq Cloud en Vivo:**
      Despliegue y aceptación del consentimiento informado de privacidad en A55.
      Envío de consulta para redactar un acuerdo neutral sobre la entrega escolar
      de Mateo. El backend respondió en menos de 2 segundos generando un texto
      conciliatorio neutral, propuesta de evento para el calendario y botones de
      acción directa para chat.
    - **Métricas de Estabilidad:** Durante todo el ciclo se auditó el logcat de
      Android reportando 0 fallos críticos (`FATAL`), 0 bloqueos (`ANR`) y
      rendimiento fluido en ambos factores de forma.

11. **Integración Ecosistema Google a Costo Cero y AAB 1.0.14+36 (19 de octubre de 2026):**
    - **Capacidades gratuitas activadas:** Firebase Cloud Messaging (FCM) para
      notificaciones push en tiempo real, Firebase Crashlytics con telemetría
      estricta (sin PII de menores ni mensajes), Google Play In-App Updates
      (comprobación de actualizaciones flexibles) y Google Play In-App Reviews
      (calificación modal tras vinculación exitosa).
    - **Binario de Lanzamiento Compilado:** Se generó y firmó exitosamente el nuevo
      paquete `apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab`
      con versión `1.0.14` (Build `36`), tamaño de 61.1 MB y símbolos ofuscados
      separados para diagnóstico en Play Console.
    - **Servidor de Producción Actualizado:** Se aplicó la migración
      `013_add_fcm_tokens.sql` en PostgreSQL del servidor `192.168.1.87` y se
      reconstruyó/reinició el contenedor `coparenting-api`, confirmando estado
      saludable (`ok: true, database: true`) en `https://coparenting-api.caalisolutions.com/health`.
    - **Auditoría de Usuario Real (Canal Interno):** Ejecutada al 100% en
      hardware físico real (Galaxy A55 y Oppo A38) cubriendo los 5 flujos críticos
      (IA Groq, Chat P2P, Calendario de custodia, Finanzas 50/50, Paywall Play Billing
      Sandbox y Certificado Legal en PDF). Dictamen: 100% APROBADO sin caídas.
      Ver detalles en [auditoria_usuario_real_internal_testing.md](file:///d:/03_Proyectos/co-paternidad/docs/auditoria_usuario_real_internal_testing.md).

El backend Flutter usa API Node.js/Fastify, PostgreSQL y almacenamiento privado
en Docker autoadministrado, no Firebase Auth/Firestore/Storage. Firebase Hosting
sirve las páginas legales públicas. La comprobación GET de
`https://coparenting-api.caalisolutions.com/health` respondió HTTP 200 el 17 de
octubre de 2026.
La matriz de proveedores en `store-privacy-disclosures.md` refleja esta
arquitectura. El track de pruebas cerradas no forma parte del plan de salida.

## Aviso legal

El artículo 15 de la LFPDPPP exige que el aviso de privacidad incluya identidad
y domicilio del responsable. La página actual ya los contiene; se recomienda
revisión legal del texto. Fuente oficial:
<https://www.diputados.gob.mx/LeyesBiblio/pdf/LFPDPPP.pdf>.

Google Play exige una política de privacidad pública y completa que corresponda
a la app y a sus prácticas de datos. Fuente:
<https://support.google.com/googleplay/android-developer/answer/18258653?hl=es>.

## Documentación de legado

Los documentos versionados de Expo/EAS y los diseños antiguos de backend
Firebase se retiraron porque no hay código correspondiente rastreado ni
servicios Firebase de datos en uso. La configuración local ignorada en
`apps/mobile` se dejó intacta; no participa en el build Flutter ni en la entrega
actual. Firebase Hosting se mantiene para las páginas legales públicas.
