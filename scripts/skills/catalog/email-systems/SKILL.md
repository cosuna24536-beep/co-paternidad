---
name: email-systems
description: Production-grade email marketing and transactional email architecture skill. Covers deliverability (SPF, DKIM, DMARC), responsive HTML email templates, lifecycle onboarding sequences, retention digests, and transactional notification design. Use when designing, coding, or optimizing email notifications or campaign sequences.
---

# Email Systems & Deliverability Skill

Guía integral y estándares de producción para diseñar, codificar e implementar sistemas de correo electrónico transaccionales y secuencias de retención para aplicaciones móviles y SaaS.

## 1. Fundamentos de Entregabilidad (Deliverability)

Para garantizar un 99%+ de llegada a la bandeja principal (evitando carpetas de Spam y Promociones):

1. **Protocolos de Autenticación DNS Obligatorios:**
   * **SPF (Sender Policy Framework):** Registro TXT que autoriza la IP de tu servidor o proveedor (Resend, SendGrid, Postmark, AWS SES) a enviar en nombre del dominio.
   * **DKIM (DomainKeys Identified Mail):** Firma criptográfica asimétrica de 2048 bits para certificar que el contenido no fue manipulado en tránsito.
   * **DMARC (Domain-based Message Authentication, Reporting, and Conformance):** Política estricta (`v=DMARC1; p=quarantine;` o `p=reject;`) que instruye a Gmail/Outlook a rechazar correos no autenticados.
2. **Higiene de Lista y Enrutamiento:**
   * Separar subdominios: `mail.coparenting.mx` para transaccionales y `news.coparenting.mx` para comunicaciones masivas.
   * Manejo automático de rebotes (*Hard Bounces*) y quejas de spam (*Spam Complaints*).
   * Headers obligatorios: `List-Unsubscribe` y `List-Unsubscribe-Post: List-Unsubscribe=One-Click`.

---

## 2. Convenciones de Plantillas HTML para Correo

Los clientes de correo (especialmente Outlook y versiones web de Gmail) utilizan motores de renderizado antiguos (Microsoft Word o WebKit restringido). Reglas no negociables:

* **Tablas HTML:** Usar layout basado en tablas (`<table role="presentation" cellpadding="0" cellspacing="0" border="0" width="100%">`).
* **CSS Inline:** Todos los estilos deben ser inyectados en línea (`style="..."`).
* **Ancho Seguro:** Contenedor central máximo de `600px` centrado con `align="center"`.
* **Tipografías Seguras:** Fallbacks a `system-ui, -apple-system, 'Segoe UI', Arial, sans-serif`.
* **Dark Mode Compatible:** Especificar `meta name="color-scheme" content="light dark"` y `meta name="supported-color-schemes" content="light dark"`.

---

## 3. Catálogo de Correos Transaccionales — CoParenting MX

### Template 1: Invitación de Co-Padre (Código de Vinculación)
* **Objetivo:** Lograr que el segundo progenitor descargue la app y se una al espacio familiar sin fricción.
* **Asunto:** `[CoParenting MX] {Nombre} te ha invitado a coordinar la crianza de {Hijo/a}`
* **Estructura:**
  * Cabecera con logo oficial.
  * Mensaje claro: "{Nombre} ha creado un espacio familiar seguro para coordinar calendarios y gastos de {Hijos}."
  * **Caja de Código Destacado:** Código de 6 dígitos en fuente grande monospace (`#2563EB`).
  * Botón CTA a Google Play Store ("Descargar y Unirme").
  * Explicación de valor: "Una sola suscripción cubre a ambos hogares. Sin anuncios."

### Template 2: Notificación de Solicitud de Intercambio de Custodia
* **Objetivo:** Notificar inmediatamente un cambio de fin de semana o festivo para pronta resolución.
* **Asunto:** `Solicitud de cambio de custodia para el {Fecha}`
* **Estructura:**
  * Resumen del cambio propuesto (Día ofrecido vs. Día solicitado).
  * Motivo y propuesta de horario.
  * Botones de acción directa con deep-links: `[Aceptar Cambio]` / `[Proponer Alternativa]`.

### Template 3: Resumen Mensual de Gastos 50/50
* **Objetivo:** Brindar transparencia financiera y evitar discusiones a fin de mes.
* **Asunto:** `Balance familiar de {Mes} - CoParenting MX`
* **Estructura:**
  * Total de gastos compartidos del mes.
  * Desglose: Pagado por Mamá vs. Pagado por Papá.
  * Saldo final: "Tienes un saldo a favor de $X" o "Saldo pendiente de liquidar: $X".
  * Botón para ver comprobantes y saldar cuenta en la app.

### Template 4: Restablecimiento Seguro de Contraseña
* **Objetivo:** Recuperación de cuenta con token de expiración corta (15 minutos).
* **Asunto:** `Restablece tu contraseña de CoParenting MX`
* **Estructura:**
  * Botón CTA con enlace temporal protegido.
  * Advertencia de seguridad: "Si no solicitaste este cambio, puedes ignorar este mensaje."
