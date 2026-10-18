# CoParenting MX: revisión de Google Cloud, facturación y preparación operativa

**Fecha de revisión:** 17 de octubre de 2026  
**Alcance:** lectura de Cloud Billing, proyecto `co-paternidad`, estado de recursos y configuración documentada en el repositorio.  
**Cambios efectuados:** ninguno. No se habilitaron servicios, no se modificaron presupuestos, no se tocó Play Console y no se compiló ni publicó un AAB.

## Resumen ejecutivo

- El informe de Cloud Billing del proyecto `co-paternidad` registra **MXN $0.00** entre el 1 y el 17 de octubre de 2026. En la vista de cuenta también se observó $0.00 para el mismo intervalo. La previsión no estaba disponible por falta de histórico suficiente.
- La cuenta muestra **siete créditos** de `Google Developer Program premium benefit`, cada uno con **$178.14** y **100% restante**. La tabla presenta vencimientos entre mayo y septiembre de 2027. No apareció un crédito promocional de $300. Estos créditos no son una bolsa única: cada emisión tiene su propio periodo y alcance.
- Hay dos presupuestos de alertas. Ninguno configura un tope de gasto: los presupuestos normales notifican, pero no detienen el uso ni los cargos.
- La app actual usa Flutter, una API Fastify y PostgreSQL autoadministrado en Docker; Firebase Hosting sirve las páginas legales. El consumo del VPS y Groq no aparece en la factura de Google Cloud.
- Se encontró una base de Firestore **en modo Datastore** sin uso declarado por el código actual. Su contenido no se pudo inspeccionar con la API de Firestore. Debe auditarse antes de decidir conservarla o retirarla.
- Antes del lanzamiento público siguen siendo prioritarios OAuth en modo de producción, confirmar el webhook de RevenueCat, respaldos con restauración comprobada y terminar el restablecimiento de contraseña.

## Facturación, créditos y límites de gasto

### Consumo observado

| Métrica | Estado observado |
| --- | --- |
| Proyecto | `co-paternidad` |
| Intervalo del informe | 1–17 de octubre de 2026 |
| Costo del proyecto | **MXN $0.00** |
| Servicios facturados en el intervalo | Ningún resultado con costo en el informe filtrado al proyecto |
| Previsión mensual | No disponible por falta de datos históricos suficientes |
| Créditos Developer Program | 7 entradas, **$178.14 cada una**, 100% restante |
| Crédito introductorio de $300 | No apareció en la lista de créditos emitidos revisada |

El informe muestra costo contabilizado, no mide por sí solo el número de unidades consumidas dentro de cuotas gratuitas. La facturación puede tardar en reflejar uso reciente; $0.00 significa que no había cargos registrados al momento de la consulta, no que el uso futuro esté limitado a cero.

### Presupuestos existentes

1. **`Economico`**: MXN $5 por mes, ámbito de toda la cuenta de facturación, incluye todos los créditos. Umbrales de gasto actual: 50%, 90% y 100%.
2. **`Copaternidad - seguimiento de creditos 2026-27`**: MXN $1,068.84, solo para `co-paternidad`, periodo personalizado del 15 de octubre de 2026 al 30 de septiembre de 2027, excluye todos los créditos. Umbrales: 50%, 80%, 90% y 100%.

La respuesta de Billing Budgets no mostró canales de correo personalizados. La regla no tenía desactivados los destinatarios IAM predeterminados; Google indica que los avisos predeterminados se envían a administradores y usuarios de la cuenta de facturación cuando se cruzan los umbrales. No fue posible verificar entrega de correos porque el gasto actual no ha disparado alertas. Un presupuesto normal **no es un límite de gasto**; no bloquea servicios ni cargos.

Documentación: [crear presupuestos y alertas](https://docs.cloud.google.com/billing/docs/how-to/budgets), [destinatarios de alertas](https://docs.cloud.google.com/billing/docs/how-to/budgets-notification-recipients).

## Arquitectura y recursos de Google Cloud

### Arquitectura de la app que aparece en el repo

- **Cliente:** Flutter, paquete `com.coparentingmx.app`; versión `1.0.11+33`.
- **API:** Node.js/Fastify en Docker, con autenticación propia, JWT y Google Sign-In.
- **Persistencia principal:** PostgreSQL en servidor autoadministrado.
- **Archivos de usuario:** volumen persistente local al servidor.
- **Suscripciones:** Google Play Billing y RevenueCat.
- **IA:** Groq Cloud con modelo Qwen por API compatible con OpenAI.
- **Firebase Hosting:** páginas públicas legales y de soporte, según `firebase.json`.

No se debe interpretar el $0 de Google Cloud como costo total de operar CoParenting MX. Los cargos del servidor/VPS, del proveedor Groq y los cobros o comisiones de tiendas/RevenueCat se consultan en sus respectivas cuentas.

### Recursos observados en el proyecto

- Hay apps Firebase registradas para Android, iOS y web, pero el cliente Flutter no declara Firebase Core, Firebase Auth, Firestore, Cloud Storage, Crashlytics ni Firebase Messaging en `pubspec.yaml`.
- `firebase.json` declara únicamente el sitio de Firebase Hosting `coparentingmx-legal`.
- No se encontraron servicios de App Engine desplegados, instancias de App Engine, Cloud Functions ni buckets de Cloud Storage.
- Las APIs de Cloud Run, Compute Engine y Cloud SQL no aparecen habilitadas en el proyecto durante esta revisión.
- Sí hay muchas APIs habilitadas, incluidas APIs de Maps/Routes, BigQuery y productos Firebase. Habilitar una API no significa que exista una instancia o que se esté facturando; el uso y los recursos creados sí pueden generar costos. No se deshabilitó ninguna API porque no se confirmó cada dependencia histórica.

### Recurso que requiere auditoría: Datastore

Cloud Resource Manager y Firestore mostraron una base `default` creada el 5 de junio de 2026 en **Firestore en modo Datastore**, ubicación `nam5`, nivel gratuito disponible. La aplicación del repo no la usa: su base de datos operativa es PostgreSQL. La base Datastore tiene `deleteProtectionState=DISABLED` y `pointInTimeRecoveryEnablement=DISABLED`.

La API de Firestore rechazó listar colecciones porque la base es Datastore Mode, que no ofrece esa API. Por tanto, **no se verificó que esté vacía**. No se eliminó ni se alteró. Si contiene datos, deben determinarse su propósito, sensibilidad, acceso, retención y necesidad de respaldo antes de decidir qué hacer. El uso de Datastore tiene cuotas gratuitas y puede generar cargos si se superan; el costo actual del proyecto sigue siendo MXN $0.00 en el periodo consultado.

Documentación: [precios de Firestore en modo Datastore](https://cloud.google.com/datastore/pricing).

## Estado operativo y riesgos

### Comprobaciones de disponibilidad

- La petición pública `GET https://coparenting-api.caalisolutions.com/health` devolvió HTTP 200 con `{"ok":true,"database":true}` durante esta revisión.
- La imagen del API tiene un healthcheck de Docker cada 30 segundos. Esto detecta fallos en el contenedor, pero no sustituye una alerta externa; la política `restart: unless-stopped` no reinicia por sí sola un proceso que permanece vivo pero marcado como `unhealthy`.
- No se encontraron políticas de alertas de Cloud Monitoring ni exportaciones de logs más allá de los sinks predeterminados `_Required` y `_Default`.
- La documentación de despliegue contiene rutas y entornos distintos para los volúmenes/host. Antes de automatizar respaldos o instalar agentes debe confirmarse cuál es el host de producción y cuáles son las rutas activas de PostgreSQL y archivos.

### OAuth de Google

La página de Google Auth Platform mostraba el estado de publicación **“Prueba”**, audiencia externa y la publicación deshabilitada hasta completar la configuración de marca. En modo de prueba solo pueden iniciar sesión las cuentas declaradas como testers; Google limita a 100 usuarios de prueba y sus autorizaciones expiran a los siete días. Completar la marca y cambiar OAuth a producción es un requisito antes de abrir el acceso al público.

Fuente oficial: [Administrar el público de una app OAuth](https://support.google.com/cloud/answer/15549945?hl=es).

### Suscripciones y RevenueCat

- El API implementa `POST /webhooks/revenuecat`, valida el encabezado secreto y sincroniza el estado de suscripción en PostgreSQL.
- La última comprobación documentada de RevenueCat, del 16 de octubre de 2026, indicó cero integraciones activas y ningún webhook configurado. Esta revisión no volvió a comprobar el panel vivo de RevenueCat; tratar el estado como **pendiente de reconfirmar**.
- Confirmar el destino de webhook, autenticación y asociación de familia/pagador; probar compra, prueba, renovación, cancelación, expiración, reembolso y restauración antes de producción.

### Recuperación de contraseña

`POST /auth/password-reset` valida el correo y responde `{ accepted: true }`, pero el código revisado no envía correo ni implementa token de restablecimiento. La app no debe presentar esta función como una recuperación operativa hasta terminar el flujo seguro y probarlo.

### Respaldo y recuperación

El repo documenta volúmenes persistentes para PostgreSQL y cargas de archivos, pero no se encontró un flujo versionado de copia automática fuera del host ni una prueba de restauración. Para producción, definir respaldo cifrado de base y archivos, retención, acceso restringido, alertas por fallos y ejercicios periódicos de restauración. Un snapshot en el mismo host no protege ante pérdida del host.

## Herramientas recomendadas

| Prioridad | Herramienta | Estado y recomendación | Costo y datos |
| --- | --- | --- | --- |
| **P0** | OAuth en producción | Completar marca, publicar la audiencia OAuth y comprobar acceso con cuentas no tester. | No es un servicio de cómputo, pero puede requerir revisión de marca/alcances de Google. |
| **P0** | RevenueCat Webhook | Reconﬁrmar en vivo y configurar/validar el webhook que actualiza PostgreSQL. | Requiere disponibilidad del API y custodia del secreto del webhook. |
| **P0** | Respaldos + prueba de restore | Automatizar PostgreSQL y archivos a un destino fuera del servidor y demostrar una restauración. | El almacenamiento/transferencia pueden generar cargos; estimarlos con tamaño y retención reales. |
| **P0** | Restablecimiento de contraseña | Implementar token de un solo uso, vencimiento, invalidación y entrega por correo; limitar intentos. | El proveedor de correo puede tener costo por volumen. No registrar tokens ni contenido sensible. |
| **P1** | Google Play Android Vitals | Revisar fallos, ANR y estabilidad en cada release interno/producción. | Ya está disponible en Play Console. |
| **P1** | Firebase Crashlytics | Añadirlo al Flutter build para errores de producción y alertas por regresiones. | Firebase lo ofrece sin costo. Actualizar política y Data Safety; evitar adjuntar mensajes, datos médicos, tokens o contenido familiar. [Crashlytics](https://firebase.google.com/products/crashlytics) |
| **P1** | Uptime check y correo de alerta | Supervisar `/health` desde fuera del VPS y notificar cuando falle API o PostgreSQL. | Cloud Monitoring incluye hasta 1 millón de ejecuciones de uptime checks por proyecto/mes sin costo; métricas y políticas tienen reglas de cobro propias. [Precios de Observability](https://cloud.google.com/products/observability/pricing?hl=en) |
| **P1** | Auditoría del Datastore heredado | Identificar datos/uso con herramientas Datastore, propietario y retención; luego decidir preservación o retiro. | No borrar hasta saber qué contiene. Datastore puede cobrar sobre cuotas gratuitas. |
| **P1** | CI con GitHub Actions | Automatizar análisis Flutter, tests, typecheck/build API y pruebas API con PostgreSQL temporal en cada PR. Sin publicación automática en Play. | Depende de minutos incluidos en el plan de GitHub. |
| **P2** | Firebase App Check | Considerar proteger el API propio: Flutter adjunta el token y Fastify lo verifica; iniciar en modo de observación antes de rechazar tráfico. | App Check no tiene costo dentro de cuotas, pero requiere cambios de cliente/servidor y puede bloquear versiones antiguas si se exige de golpe. No reemplaza JWT ni autorización familiar. [Backend propio](https://firebase.google.com/docs/app-check/custom-resource-backend?authuser=19&hl=en) |
| **P2** | Firebase Test Lab | Usarlo como matriz de regresión Android además de probar teléfonos reales. | En Blaze hay cuotas gratuitas de 30 minutos/día en dispositivos físicos y 60 minutos/día virtuales; por encima, tarifas por dispositivo/hora. [Cuotas y precios](https://firebase.google.com/docs/test-lab/usage-quotas-pricing) |
| **P2** | Firebase Cloud Messaging | Añadir push para cambios entre dispositivos solo si se prioriza esa función. Usar contenido genérico en la notificación; cargar los datos tras autenticación. | FCM no tiene costo de envío, pero exige integración, permisos y actualización de privacidad/Data Safety. [FCM](https://firebase.google.com/docs/cloud-messaging) |
| **P3** | Firebase Performance Monitoring | Añadir después de obtener una línea base y necesitar trazas de arranque/red para encontrar cuellos de botella. | Firebase lo ofrece sin costo; las mediciones siguen siendo datos de diagnóstico y deben reflejarse en las declaraciones correspondientes. |

Firebase pricing: [productos sin costo y cuotas](https://firebase.google.com/pricing). Test Lab cobra tiempo por dispositivo por encima de sus cuotas; presupuestos de Billing no son topes automáticos.

## No recomendar para la arquitectura actual

- No mover ahora datos de familias a Firestore, Cloud SQL o Cloud Storage solo porque sus APIs estén habilitadas. La base operativa es PostgreSQL y cambiarla añade migración, costo, seguridad y trabajo de privacidad.
- No crear backend duplicado en Cloud Run/Functions sin una decisión de migración y cálculo de costo.
- No añadir Firebase Analytics o publicidad al build actual sin una necesidad concreta y actualización previa de aviso de privacidad y Google Play Data Safety.
- No activar un spend cap sin decidir explícitamente qué servicios se pausarían: puede interrumpir funciones cuando se alcance el importe. Los presupuestos existentes son alertas, no topes.

## Discrepancias de documentación que conviene corregir

- `ARQUITECTURA_TECNICA.md` aún indica versión `1.0.6+27`, Express, Gemini y una integración de IA diferente a la actual.
- `docs/store-privacy-disclosures.md` conserva referencias a AAB `1.0.9+31` y al estado del runtime de IA que ya no coinciden con el estado más reciente del proyecto.
- `docs/infrastructure-options.md` describe la arquitectura vigente, pero debe complementarse con la existencia del recurso heredado Datastore (sin implicar que la app actual lo use).
- `docs/store-readiness-status.md` refleja AAB `1.0.11+33` en pruebas internas y una comprobación de salud del API. Es la referencia más reciente de estado de release encontrada.

## Próximos pasos recomendados

1. Terminar OAuth de producción y reconfirmar/configurar RevenueCat Webhooks.
2. Resolver recuperación de contraseña y respaldos/restauración antes de invitar a usuarios públicos.
3. Auditar Datastore Mode sin borrar datos y alinear las rutas reales del host de producción.
4. Añadir Crashlytics y una alerta externa de salud; implementar CI que nunca publique automáticamente.
5. Actualizar privacidad/Data Safety por cada SDK nuevo y corregir la documentación técnica desactualizada.
6. Mantener la prueba interna actual y ampliar a Test Lab solo si el esfuerzo de pruebas manuales lo justifica y se respetan las cuotas gratuitas.

## Referencias del proyecto

- `docs/infrastructure-options.md`
- `docs/store-readiness-status.md`
- `docs/store-privacy-disclosures.md`
- `docs/store-subscriptions.md`
- `firebase.json`
- `apps/mobile-flutter/pubspec.yaml`
- `apps/api/src/server.ts`
- `deploy/selfhost/docker-compose.yml`
- `deploy/selfhost/docker-compose.linux.yml`
