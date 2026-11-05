---
name: security-pii-auditor
description: Auditoría de seguridad y protección de datos personales de menores (PII) en backend Fastify, base de datos PostgreSQL y Flutter para CoParenting MX (LFPDPPP y Google Play Families).
---

# Seguridad & Protección de Datos de Menores (PII) — CoParenting MX

CoParenting MX gestiona información jurídica y médica de **menores de edad** (nombres, edades, alergias, diagnósticos, esquemas de vacunación, custodia y aportaciones económicas). Esta skill establece el protocolo técnico para blindar el sistema contra brechas, accesos no autorizados y cumplir con la **Ley Federal de Protección de Datos Personales en Posesión de los Particulares (LFPDPPP)** en México y la política de Familias de Google Play.

---

## 1. Convenciones Críticas de Backend (Fastify / TypeScript)

- **Cero Inyecciones SQL (Inmutable):**
  - **PROHIBIDO** concatenar o interpolar strings en queries de PostgreSQL (`${var}`).
  - Usar SIEMPRE parámetros posicionales (`$1`, `$2`, `$3`) del driver `pg`.
- **Validación de Esquemas con Zod:**
  - Todo endpoint que reciba `body`, `query` o `params` DEBE validar la entrada usando un esquema Zod antes de tocar la base de datos o lógica de negocio.
- **Autorización por Familia y Rol:**
  - El token JWT identifica al usuario autenticado (`req.user.id`).
  - NUNCA confiar en el `familyId` enviado por el cliente sin verificar en la tabla `family_members` que:
    1. El usuario pertenezca a esa familia (`user_id = $1 and family_id = $2 and is_active = true`).
    2. El rol sea el adecuado (`payer`, `coParent`, `guardian`, `viewer`).
  - Roles de solo lectura (`viewer`) no deben poder crear gastos, acuerdos ni modificar fichas médicas.
- **Redacción de Logs Sensibles:**
  - Fastify debe tener configurado `redact: ['req.headers.authorization', 'req.body.password', 'req.body.idToken']` para que ningún token ni contraseña quede guardado en los logs de producción en Ubuntu.
- **Webhooks Seguros (RevenueCat / Stripe):**
  - Validar firmas mediante `timingSafeEqual` para prevenir ataques de temporización (*timing attacks*).

---

## 2. Protección de Datos de Niños y Privacidad en la App

- **Almacenamiento Local Seguro:**
  - Tokens de autenticación y claves de sesión DEBEN almacenarse en `FlutterSecureStorage` (con `AndroidOptions(encryptedSharedPreferences: true)` y `KeychainAccessibility.first_unlock` en iOS).
  - Nunca guardar credenciales ni datos médicos en `SharedPreferences` en texto plano.
- **Descarga y Visualización de Archivos Médicos y Legales:**
  - Los endpoints de descarga de archivos (`/families/:familyId/files/:fileId/download`) deben validar la membresía activa de la familia antes de servir el stream de bytes.
  - Almacenar los archivos en el servidor fuera del web root público (ej. `/data/uploads/` en Docker) para que no sean accesibles sin autenticación.
- **Derecho al Olvido (Eliminación de Cuenta):**
  - Mantener funcional el endpoint `/privacy/account-deletion` y el enlace de soporte legal (`https://coparentingmx-legal.web.app/legal/delete-account.html`) para cumplir con los lineamientos de Google Play.

---

## 3. Checklist Pre-Despliegue de Seguridad

- [ ] ¿Todos los queries SQL usan `$1`, `$2`?
- [ ] ¿Los endpoints de custodia y finanzas validan que el usuario sea `payer` o `coParent` activo?
- [ ] ¿Ningún dato sensible (contraseñas, tokens) se imprime en la consola o `debugPrint`?
- [ ] ¿Las cabeceras de seguridad de Fastify (`@fastify/helmet`, CORS y rate-limit) están activas?
- [ ] ¿Los archivos adjuntos de menores se transmiten únicamente sobre HTTPS?
