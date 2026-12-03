# Plan Maestro de Integración: Ecosistema Google a Costo Cero ($0.00 MXN)
## CoParenting MX (`com.coparentingmx.app`)

**Fecha de Creación:** 19 de octubre de 2026  
**Objetivo:** Maximizar el valor técnico, estabilidad, retención de usuarios y seguridad del proyecto utilizando exclusivamente servicios y cuotas permanentes gratuitas de Google (Google Cloud Platform, Firebase y Google Play Console), garantizando **$0.00 de costo**.

---

## 1. Matriz de Servicios de Google a Costo $0.00

| Servicio de Google | Función en CoParenting MX | Límite / Cuota Gratuita Permanente | Mecanismo de Control de Costo |
| :--- | :--- | :--- | :--- |
| **Firebase Cloud Messaging (FCM)** | Notificaciones push en tiempo real para chat P2P, recordatorios de calendario, gastos compartidos y alertas médicas/escolares. | **Ilimitado y 100% gratuito** de por vida (Google no cobra por envío de push vía FCM API HTTP v1). | Ninguno requerido; no genera cargos bajo ninguna circunstancia. |
| **Firebase Crashlytics** | Monitoreo y diagnóstico automático de excepciones y caídas en dispositivos físicos Android en producción. | **100% gratuito** sin límite de incidentes reportados. | Configurado en modo estricto: sin recopilación de PII (información de menores o mensajes) para cumplir 100% con Google Play Privacy. |
| **Firebase Remote Config** | Configuración remota no bloqueante (parámetros `maintenance_mode` y `maintenance_message` para banner informativo en Inicio). | **100% gratuito** sin límite de uso comercial estándar en Spark/Blaze. | Valores por defecto locales seguros (`false` y `""`) y `fetchTimeout` de 5 s; ver [docs/firebase-gratis/README.md](firebase-gratis/README.md). |
| **Firebase Performance Monitoring** | Medición automática de arranque, renderizado de pantallas y traza única `home_initial_load` en Inicio. | **100% gratuito** para aplicaciones móviles. | Sin instrumentación masiva por pantalla ni PII; ver [docs/firebase-gratis/README.md](firebase-gratis/README.md). |
| **Firebase In-App Messaging** | Entrega de avisos y campañas configuradas en Firebase Console dentro de la app. | **100% gratuito** sin costo por envío ni impresiones. | Sin campañas ni mensajes de prueba hardcodeados en código; ver [docs/firebase-gratis/README.md](firebase-gratis/README.md). |
| **Google Play In-App Updates API** | Notificación y descarga flexible o inmediata de nuevas versiones de la app directamente desde Play Store. | **100% gratuito** provisto por el sistema operativo Android / Play Core. | Nativo de Google Play; no requiere servidores externos. |
| **Google Play In-App Review API** | Solicitud modal oficial de calificación y reseña de 5 estrellas en Play Store sin sacar al usuario de la app. | **100% gratuito** gestionado por cuotas de frecuencia de Google Play. | Disparado únicamente tras hitos de satisfacción (vinculación familiar exitosa o acuerdo guardado). |
| **Google Cloud Storage (Respaldos BD)** | Almacenamiento seguro fuera del sitio para respaldos cifrados diarios de PostgreSQL. | **Capa Spark / Always Free:** 5 GB de almacenamiento, 1 GB de transferencia saliente diaria. | Política de rotación automática (retención de 30 días, ~300 MB totales). Fotos y archivos pesados se mantienen en el VPS local para blindar la cuota. |
| **Firebase Hosting (Existente)** | Servidor de páginas legales públicas (`/legal/terms.html`, `/legal/privacy.html`, etc.). | **10 GB almacenamiento y 360 MB/día** de transferencia gratuitos. | Ya operativo respondiendo en `https://coparentingmx-legal.web.app/` con consumo mínimo. |

---

## 2. Arquitectura de Notificaciones Push (FCM)

```mermaid
graph TD
    A[Dispositivo Móvil Flutter Progenitor 1] -->|1. Acción: Nuevo mensaje o gasto| B[Backend Fastify Node.js]
    B -->|2. Guarda en PostgreSQL| C[(PostgreSQL DB)]
    B -->|3. Consulta FCM Token del Progenitor 2| C
    B -->|4. Envía Push payload vía Firebase Admin SDK| D[Google FCM HTTP v1 Service]
    D -->|5. Entrega notificación push en segundo plano| E[Dispositivo Móvil Flutter Progenitor 2]
    E -->|6. Abre la pantalla correspondiente| E
```

### Eventos con Notificación Push Automática:
1. **Mensajería P2P:** *"Nuevo mensaje de [Nombre]"*
2. **Calendario y Custodia:** *"Nuevo evento programado: [Título del evento] para el [Fecha]"*
3. **Gastos Compartidos:** *"Nuevo gasto registrado por $[Monto]: [Concepto]"*
4. **Acuerdos y Mediación IA:** *"Se ha generado una nueva propuesta de acuerdo"*

---

## 3. Política de Privacidad y Crashlytics Estricto
Conforme a los lineamientos de Google Play 2026 y la Ley Federal de Protección de Datos Personales en Posesión de los Particulares (LFPDPPP):
- **Datos enviados a Crashlytics:** Únicamente trazas técnicas de excepciones (`StackTrace`), versión de Android, fabricante/modelo y memoria disponible.
- **Datos expresamente bloqueados:** Identificadores personales, correos, nombres de menores, importes monetarios y contenido de chats/acuerdos.

---

## 4. Estrategia de Respaldos Cifrados a Cloud Storage ($0.00)
- Un script en el servidor de producción ejecuta diariamente:
  ```bash
  pg_dump -Fc coparenting_db | openssl enc -aes-256-cbc -salt -pbkdf2 | gcloud storage cp - gs://coparenting-db-backups/backup-$(date +%Y%m%d).dump.enc
  ```
- Se aplica una regla de ciclo de vida en el bucket de GCS:
  - Eliminar objetos con más de 30 días de antigüedad.
  - Con un tamaño estimado de 10 MB por respaldo diario, 30 días ocupan ~300 MB, muy por debajo del límite permanente gratuito de 5,000 MB (5 GB).
