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
| Documentos | legales, escolares, medicos, emergencia | Muy alta | Uploads con reglas estrictas de Storage. |
| Billing | product id, entitlement, periodo | Alta | Solo estado normalizado de suscripcion. |
| Auditoria | actor, accion, recurso, timestamp | Alta | Necesario para trazabilidad y abuso. |

## Limites De Seguridad Del Producto

- No posicionar el producto como mediador legal.
- Usar "Centro de Acuerdos" en v1 en lugar de chat IA libre.
- Si IA se activa despues, describirla como ayuda de redaccion neutral y
  propuestas.
- La IA no debe dar consejo legal, diagnostico psicologico/familiar,
  recomendaciones de custodia ni cambios automaticos.
- Toda accion de acuerdo requiere confirmacion humana explicita.
- Los hijos no inician sesion, no mandan mensajes, no votan y no reciben
  notificaciones en v1.
- Cualquier participacion futura de hijos requiere revisar edad, consentimiento,
  visibilidad y reglas legales.

## Requisitos De Acceso

- El backend controla entitlements y acceso familiar.
- Firestore y Storage autorizan por `familyId`, rol, membresia activa y
  `essential_access` usable.
- La UI puede ocultar funciones bloqueadas, pero no es frontera de seguridad.
- Los codigos de invitacion son documentos backend-only.
- Suscripciones y auditoria son escrituras backend-only.
- Familias expiradas pasan a lectura limitada.
- Otro adulto autorizado puede convertirse en payer tras fallo de pago o
  expiracion.

## Eliminacion Y Exportacion De Cuenta

Antes de enviar a stores, implementar o documentar:

- Entrada en app: Privacidad y soporte > Eliminar cuenta.
- Reautenticacion del usuario antes de eliminar.
- Explicacion clara entre cancelar suscripcion y eliminar datos.
- Flujo de soporte para datos compartidos entre mas de un adulto.
- Flujo de solicitud de exportacion de datos personales y familiares.
- Politica de retencion para auditoria, finanzas y documentos legales.

La eliminacion no debe destruir silenciosamente registros familiares compartidos
donde otro adulto tenga acceso legitimo. Se necesita una politica revisada para
registros compartidos, retenciones legales, auditoria y billing.

Estado implementado en MVP: la app movil ya puede iniciar solicitudes
`data_export` y `account_deletion` por Cloud Functions. La solicitud de
eliminacion requiere reautenticacion con password antes de registrarse. La
ejecucion real de exportar/borrar datos sigue pendiente de politica legal y
proceso operativo.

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

Si despues se agrega analitica, crash reporting, push notifications o servicios
IA, actualizar disclosures y Politica de Privacidad antes de release.

## Gates De Seguridad

- `npm audit --omit=dev --audit-level=high` pasa en raiz, mobile y functions.
- Firestore Rules tests pasan.
- Storage Rules tests pasan.
- El webhook RevenueCat requiere secreto `Authorization`.
- No se commitean `.env`, secretos, service accounts ni certificados privados.
- Firebase Auth solo habilita metodos de login intencionales.
- Reglas Firebase de produccion no permiten lectura/escritura publica.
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
