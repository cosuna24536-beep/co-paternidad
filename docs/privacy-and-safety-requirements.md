# CoParenting MX - Requisitos De Privacidad Y Seguridad

CoParenting MX maneja datos familiares sensibles. Este documento es checklist de
producto e ingenieria, no asesoria legal. Las politicas finales deben revisarse
con un abogado antes de enviar la app a stores.

## Categorias De Datos

| Categoria | Ejemplos | Sensibilidad | Notas |
| --- | --- | --- | --- |
| Cuenta | nombre adulto, email, auth uid | Alta | Requerido para login y acceso familiar. |
| Perfil de hijo | nombre, fecha de nacimiento, avatar | Muy alta | En v1 los hijos son perfiles, no usuarios. |
| Coordinacion familiar | eventos, notas, acuerdos | Muy alta | Siempre por `familyId` y rol. |
| Gastos | monto, pagador, estado, recibos | Muy alta | La app no guarda datos de tarjetas. |
| Documentos | legales, escolares, medicos, emergencia | Muy alta | API autenticada y almacenamiento privado en el servidor autoadministrado. |
| Billing | product id, entitlement, periodo | Alta | Solo estado normalizado de suscripcion. |
| Auditoria | actor, accion, recurso, timestamp | Alta | Necesario para trazabilidad y abuso. |

## Limites De Seguridad Del Producto

- No posicionar el producto como mediador legal.
- El asistente de IA es opcional. Antes de enviar texto a Groq Cloud AI,
  la app muestra una divulgación y solicita consentimiento.
  Verificar ese flujo en el AAB que se distribuya; builds anteriores pueden no
  incluirlo.
- La IA no debe dar consejo legal, diagnostico psicologico/familiar,
  recomendaciones de custodia ni cambios automaticos.
- Toda accion de acuerdo requiere confirmacion humana explicita.
- Los hijos no inician sesion, no mandan mensajes, no votan y no reciben
  notificaciones en v1.
- Cualquier participacion futura de hijos requiere revisar edad, consentimiento,
  visibilidad y reglas legales.

## Requisitos De Acceso

- El backend controla entitlements y acceso familiar.
- La API y PostgreSQL autorizan por `familyId`, rol, membresía activa y
  `essential_access` usable. Los archivos se sirven desde almacenamiento privado
  del servidor autoadministrado mediante rutas autenticadas.
- La UI puede ocultar funciones bloqueadas, pero no es frontera de seguridad.
- Los codigos de invitacion son documentos backend-only.
- Suscripciones y auditoria son escrituras backend-only.
- Familias expiradas pasan a lectura limitada.
- Otro adulto autorizado puede convertirse en payer tras fallo de pago o
  expiracion.

## Eliminacion Y Exportacion De Cuenta

Antes de enviar a stores, implementar o documentar:

- Entrada en app: Configuración > Cuenta > Eliminar cuenta.
- Reautenticacion del usuario antes de eliminar.
- Explicacion clara entre cancelar suscripcion y eliminar datos.
- Flujo de soporte para datos compartidos entre mas de un adulto.
- Flujo de solicitud de exportacion de datos personales y familiares.
- Politica de retencion para auditoria, finanzas y documentos legales.

La eliminacion no debe destruir silenciosamente registros familiares compartidos
donde otro adulto tenga acceso legitimo. Se necesita una politica revisada para
registros compartidos, retenciones legales, auditoria y billing.

Estado implementado en MVP: la app movil inicia una solicitud autenticada
`account_deletion` y cierra la sesion. El backend registra la solicitud como
`pending`; no hay un proceso automatico de borrado ni una promesa de 24-48 horas.
El soporte debe revisar y ejecutar las solicitudes conforme a la politica de
retencion de datos compartidos. La solicitud no cancela la suscripcion. La
exportacion tambien requiere un proceso operativo para generar y entregar los
datos.

## Disclosures De Privacidad En Stores

Apple App Privacy y Google Play Data Safety deben coincidir con la
implementacion real antes de review. No enviar respuestas adivinadas.

Probablemente habra que declarar:

- Identificadores de cuenta.
- Informacion de contacto.
- Contenido generado por usuarios.
- Informacion financiera relacionada con compras y gastos.
- Fotos/archivos si se suben recibos, diario o documentos.
- Diagnosticos si se agrega crash reporting o analitica.

Si se agrega analítica, crash reporting, push notifications o nuevos proveedores
de IA, actualizar disclosures y la política de privacidad antes de release. El
cliente Flutter tiene `AI_FEATURE_ENABLED=true` por defecto y el backend cuenta
con el interruptor independiente `AI_FEATURE_ENABLED` (apagado en `.env.example`);
verificar el valor real del servidor antes de cada release. El proveedor configurado en el código, despliegue y variables de entorno es Groq Cloud con el modelo `qwen/qwen3.8-27b`. El consumo, límites y cuotas se monitorean directamente en el panel de uso de Groq Cloud y mediante la variable `GROQ_API_KEY`.

## Gates De Seguridad

- Revisar dependencias con los comandos de validación definidos en cada paquete.
- La API autentica y autoriza cada acceso a datos y archivos familiares.
- El webhook RevenueCat requiere secreto `Authorization`.
- No se commitean `.env`, secretos, service accounts ni certificados privados.
- Tipos y tamanos de archivos subidos estan restringidos.
- Uploads familiares aceptan imagenes y PDF, maximo 10 MB, y requieren
  `essential_access` usable.
- Acceso admin/backoffice esta separado de usuarios normales.

## Paginas Publicas Necesarias

Minimo publicar URLs para:

- Politica de Privacidad.
- Terminos y Condiciones.
- Eliminacion de Cuenta y Datos.
- Contacto de soporte.

Estas paginas deben estar estables antes de review porque Apple y Google revisan
las URLs enviadas.

Plantillas locales:

- `public/legal/privacy.html`
- `public/legal/terms.html`
- `public/legal/delete-account.html`
- `public/legal/support.html`

No enviar a stores mientras conserven placeholders entre corchetes.
