# CoParenting MX - Store Subscriptions

Estado actual: Aplicación móvil en Flutter (`apps/mobile-flutter`) con backend API contenerizado en Docker (Node.js + PostgreSQL) y validación de compras vía RevenueCat SDK y Webhooks.

## Planes y Suscripciones Oficiales

| Plan | Store product id | Precio propuesto | Prueba propuesta | Entitlements | Cupo IA |
| :--- | :--- | ---: | ---: | :--- | :--- |
| Gratis | No aplica | `$0 MXN` | Permanente | Ninguno | Sin IA; anuncios pendientes de integración |
| **Familiar Esencial** | `essential_monthly` | `$69.00 MXN/mes` | 14 días | `essential_access` | 10 consultas por familia/mes |
| **Familiar Plus IA (Mensual)** | `plus_ia_monthly` | `$139.00 MXN/mes` | 10 días | `essential_access`, `ai_access` | 25/mes; máximo 10 durante prueba |
| **Familiar Plus IA (Anual)** | `plus_ia_yearly` | `$999.00 MXN/año` | 10 días | `essential_access`, `ai_access` | 25/mes; máximo 10 durante prueba |

Estos son los términos comerciales acordados para configurar. No confirman que
Google Play o RevenueCat ya tengan esos productos, precios u ofertas activos.

## Modelo Familiar

- La suscripcion desbloquea una familia completa, no solo al usuario comprador.
- `payer` paga y administra la suscripcion familiar.
- `coParent` y `guardian` pueden usar las funciones desbloqueadas sin pagar otra suscripcion.
- `viewer` tiene acceso limitado y auditable.
- Si la familia ya tiene `essential_access` usable, la app movil no debe mostrar
  compra duplicada a otros adultos autorizados.
- Con una suscripcion activa, solo `payer` debe ver opciones de upgrade a
  `plus_ia_monthly`.
- Si la suscripcion expira o falla, otro adulto autorizado puede tomar el pago.
- En v1, los hijos son perfiles/datos. No tienen login, mensajeria ni voto propio.
- El rol futuro `childParticipant` debe quedar bloqueado hasta revisar edad, consentimiento, privacidad y reglas legales.

## Reglas De Acceso

- Gratis: crear familia, perfiles de hijos, calendario compartido y chat básico; sin IA.
- Esencial: Gratis sin anuncios, más gastos, recibos, documentos, reportes, acuerdos y organización completa; 10 consultas IA por familia/mes.
- Plus IA: todo Esencial y 25 consultas IA por familia/mes; durante prueba, máximo 10 consultas.
- La IA no debe dar consejo legal, diagnosticar temas psicologicos o familiares, ni aplicar cambios sin confirmacion humana.

## Stores

### Apple App Store

- Usar un solo grupo de suscripciones porque el usuario debe tener una sola suscripcion activa.
- Ordenar `plus_ia_monthly` como nivel superior y `essential_monthly` como nivel inferior.
- Mostrar estado de suscripcion, precio, trial, renovacion y forma de gestionar/cancelar desde la app.
- Escuchar App Store Server Notifications en backend para cambios de estado.

Referencia oficial: https://developer.apple.com/app-store/subscriptions/

### Google Play

- Crear productos/base plans equivalentes para Esencial y Plus IA.
- Manejar upgrade/downgrade, cancelacion, gracia y pagos fallidos desde backend.
- Mostrar precio, trial, renovacion y cancelacion de forma clara.

Referencia oficial: https://support.google.com/googleplay/android-developer/answer/12154973

## RevenueCat Recomendado

La aplicación actual usa Flutter y `purchases_flutter`. RevenueCat no reemplaza
el modelo familiar: informa el estado de compra; el backend decide qué familia
queda desbloqueada y aplica los cupos de IA.

Referencias:

- https://www.revenuecat.com/docs/getting-started/installation/flutter

## Backend Requerido

Colecciones/tablas minimas:

- `families`: espacio familiar y configuracion general.
- `family_members`: usuario, `familyId`, rol, estado de invitacion y permisos.
- `family_subscriptions`: `familyId`, `payerUserId`, plan, store, product id, estado, periodo actual y entitlements.
- `billing_events`: eventos normalizados de Apple, Google o RevenueCat.
- `agreement_requests`: solicitudes estructuradas del Centro de Acuerdos.
- `audit_entries`: cambios de acceso, pagos, acuerdos y acciones sensibles.

Reglas de seguridad:

- No confiar en client-side gating para proteger funciones pagadas.
- Validar recibos, webhooks y customer ids en backend.
- No guardar datos de tarjeta; stores/RevenueCat manejan pago.
- Autorizar cada lectura/escritura por `familyId` y rol.
- Mantener modo lectura limitada cuando la suscripcion expira.
- Permitir que otro adulto autorizado tome el pago cuando el `payer` falla o expira.

## Flujo Critico De Produccion

1. Usuario compra o inicia trial desde la app movil.
2. Store confirma compra.
3. RevenueCat o backend recibe la actualizacion.
4. Backend valida el evento y actualiza `family_subscriptions`.
5. App consulta `families/{familyId}/subscriptions/current` y recibe
   entitlements normalizados.
6. UI muestra funciones segun `essential_access` y `ai_access`.
7. Cambios sensibles se registran en `audit_entries`.

## Implementacion Actual En App Movil

- `familyId` se usa como `appUserID` de RevenueCat.
- Antes de comprar o restaurar, la app envia atributos RevenueCat:
  - `coparenting_family_id`
  - `coparenting_purchaser_uid`
  - `coparenting_purchaser_email` cuando existe
- El webhook usa `coparenting_purchaser_uid` para guardar `payerUserId` si ese
  usuario es miembro activo de la familia. Si el evento no trae comprador
  valido, conserva el `payerUserId` previo.
- La familia activa queda persistida por usuario en el dispositivo y en
  `users/{uid}.activeFamilyId`.
- El paywall movil carga offerings de RevenueCat, compra paquetes y restaura
  compras cuando existen claves/productos reales.
- El cliente de RevenueCat usa el UUID de la familia como App User ID y envía
  `coparenting_family_id`; antes de una compra añade `coparenting_purchaser_uid`
  para que el webhook asocie la compra a la familia y al pagador correctos.
- El offering activo debe incluir paquetes de Esencial, Plus mensual y Plus
  anual; la app no cae a un producto distinto si falta el plan seleccionado.
- Si la familia ya tiene Esencial activo, el paywall evita compra duplicada para
  co-padre, guardian o viewer. El payer solo ve paquetes Plus IA cuando existen
  en RevenueCat.
- `essential_access` desbloquea el core: calendario, gastos, Centro de
  Acuerdos, recibos, documentos y fotos del diario.
- `ai_access` identifica Plus IA; el backend limita 25 consultas por mes calendario UTC.
- Esencial utiliza `essential_access` y tiene 10 consultas de IA por mes calendario UTC.
- En prueba Plus se permiten hasta 10 consultas; Esencial conserva su cupo de
  10 consultas mensuales durante sus 14 días de prueba.
- El cliente solo considera usable un entitlement si la suscripcion esta
  `active`, `trialing` o `canceled` con periodo vigente. `expired` no desbloquea
  funciones aunque el arreglo de entitlements venga poblado.
- Firestore Rules y Storage Rules tambien exigen `essential_access` usable para
  escrituras core; la UI no es la frontera de seguridad.
- Calendario y gastos se crean por Cloud Functions para auditar `event.created`
  y `expense.created`.
- El Centro de Acuerdos escribe por Cloud Functions para auditar
  `agreement.created` y `agreement.{status}`.
- La metadata de archivos familiares se registra por Cloud Function
  `registerFamilyFile` para escribir auditoria `file.uploaded`; el cliente no
  puede falsificar metadata en Firestore.
- Si no hay suscripcion confirmada por backend, la app conserva onboarding y
  paywall, pero bloquea acciones core.
