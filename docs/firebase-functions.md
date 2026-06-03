# CoParenting MX - Firebase Functions

## Objetivo

Las operaciones sensibles no deben depender del cliente. Este modulo mueve al backend:

- Generar codigos de invitacion.
- Crear familia, miembro `payer` inicial y primer perfil de hijo.
- Crear perfiles adicionales de hijos con auditoria.
- Aceptar codigos de invitacion.
- Administrar roles y bajas de adultos autorizados con auditoria.
- Crear eventos y gastos con auditoria.
- Crear y responder solicitudes del Centro de Acuerdos con auditoria.
- Procesar webhooks de RevenueCat.
- Simular `essential_access` en emuladores locales, sin exponerlo en produccion.
- Registrar metadata y auditoria de archivos familiares despues de subir a
  Storage.
- Iniciar solicitudes de exportacion y eliminacion de cuenta.
- Escribir auditoria backend-only.

## Archivos

- `functions/src/index.ts`
- `functions/src/billingNormalization.ts`
- `functions/test/billingNormalization.test.mjs`
- `functions/package.json`
- `functions/tsconfig.json`

## Comandos

```bash
npm run functions:install
npm run functions:build
npm --prefix functions test
npm run firebase:emulators
```

## Functions Exportadas

### `createFamilySpace`

Callable function. Requiere usuario autenticado. Crea el documento
`families/{familyId}`, el miembro `payer` del usuario autenticado, el primer
perfil opcional de hijo, actualiza `users/{uid}.activeFamilyId` y escribe
auditoria `family.created`. El cliente no puede crear familias ni miembros
iniciales directamente por reglas Firestore.

Input:

```ts
{
  familyName: string;
  displayName: string;
  childName?: string;
}
```

Output:

```ts
{
  familyId: string;
  childId: string | null;
}
```

### `createInviteCode`

Callable function. Requiere usuario autenticado y que el usuario sea `payer`, `coParent` o `guardian` activo de la familia.

Input:

```ts
{
  familyId: string;
}
```

Output:

```ts
{
  code: string;
  expiresAt: number;
}
```

### `acceptInviteCode`

Callable function. Requiere usuario autenticado. Valida que el codigo exista, este activo y no haya expirado. Crea miembro `coParent` y consume el codigo en una transaccion.

Input:

```ts
{
  inviteCode: string;
  displayName: string;
}
```

Output:

```ts
{
  familyId: string;
}
```

### `createChildProfile`

Callable function. Requiere usuario autenticado, rol `payer`, `coParent` o
`guardian`, y `essential_access` usable. Crea un perfil de menor activo y
auditoria `child.created`. El cliente no escribe `children` directamente.

Input:

```ts
{
  familyId: string;
  displayName: string;
  birthDate?: string | null; // YYYY-MM-DD
}
```

Output:

```ts
{
  childId: string;
}
```

### `updateFamilyMemberRole`

Callable function. Requiere usuario autenticado. Solo el `payer` de rol o el
`payerUserId` de la suscripcion familiar puede cambiar roles. No permite cambiar
el propio rol ni asignar/modificar el rol `payer`. Escribe auditoria
`member.role_updated`.

Input:

```ts
{
  familyId: string;
  memberUserId: string;
  role: 'coParent' | 'guardian' | 'viewer';
}
```

Output:

```ts
{
  memberUserId: string;
  role: 'coParent' | 'guardian' | 'viewer';
}
```

### `deactivateFamilyMember`

Callable function. Requiere usuario autenticado. Solo el `payer` de rol o el
`payerUserId` de la suscripcion familiar puede desactivar adultos. No permite
desactivar la propia cuenta, un miembro con rol `payer`, ni al pagador de una
suscripcion familiar aun vigente. Escribe auditoria `member.deactivated`.

Input:

```ts
{
  familyId: string;
  memberUserId: string;
}
```

Output:

```ts
{
  memberUserId: string;
  isActive: false;
}
```

### `handleRevenueCatWebhook`

HTTP function. Valida el header `Authorization` contra el secreto `REVENUECAT_WEBHOOK_AUTH_HEADER` y actualiza `families/{familyId}/subscriptions/current`.

Configurar secreto:

```bash
npx firebase-tools@15.18.0 functions:secrets:set REVENUECAT_WEBHOOK_AUTH_HEADER
```

En RevenueCat, configurar el mismo valor como Authorization Header Value del webhook.

La normalizacion de producto, entitlements y estado esta separada en
`billingNormalization.ts`. Los eventos no reconocidos se normalizan a `none`
para no desbloquear una familia por default.

### `grantEmulatorEssentialAccess`

Callable function solo para desarrollo local. Si `FUNCTIONS_EMULATOR` no es
`true`, responde `permission-denied`. En emuladores, un miembro activo puede
crear una suscripcion `trialing` de 14 dias con `essential_access` para validar
calendario, gastos, acuerdos y archivos sin RevenueCat sandbox.

Input:

```ts
{
  familyId: string;
}
```

Output:

```ts
{
  familyId: string;
  planId: 'essential_monthly';
  status: 'trialing';
  entitlements: ['essential_access'];
  currentPeriodEndsAt: number;
}
```

### `createFamilyEvent`

Callable function. Requiere usuario autenticado, rol `payer`, `coParent` o
`guardian`, `essential_access` usable y perfil de hijo activo. Crea un evento
confirmado y auditoria `event.created`.

Input:

```ts
{
  familyId: string;
  childId: string;
  title: string;
  date: string; // YYYY-MM-DD
  time?: string | null;
  location?: string | null;
}
```

Output:

```ts
{
  eventId: string;
}
```

### `createFamilyExpense`

Callable function. Requiere usuario autenticado, rol gestor, `essential_access`
usable y perfil de hijo activo. Crea un gasto pendiente en MXN y auditoria
`expense.created`.

Input:

```ts
{
  familyId: string;
  childId: string;
  description: string;
  amountMXN: number;
}
```

Output:

```ts
{
  expenseId: string;
}
```

### `createAgreementRequest`

Callable function. Requiere usuario autenticado, rol `payer`, `coParent` o
`guardian`, y `essential_access` usable. Valida que el perfil de hijo este activo
y que el adulto asignado sea miembro activo. Crea la solicitud en estado
`pending` y escribe auditoria `agreement.created`.

Input:

```ts
{
  familyId: string;
  childId: string;
  assignedToUserId: string;
  type: 'schedule_change' | 'expense_review' | 'document_request';
  title: string;
  description: string;
}
```

Output:

```ts
{
  agreementId: string;
}
```

### `respondToAgreementRequest`

Callable function. Requiere usuario autenticado, rol gestor y `essential_access`
usable. Solo el adulto asignado puede responder una solicitud `pending`.
Actualiza el estado a `accepted`, `countered` o `declined` y escribe auditoria
`agreement.{status}`.

Input:

```ts
{
  familyId: string;
  agreementId: string;
  status: 'accepted' | 'countered' | 'declined';
}
```

Output:

```ts
{
  agreementId: string;
  status: 'accepted' | 'countered' | 'declined';
}
```

### `requestDataExport`

Callable function. Requiere usuario autenticado. Crea o reutiliza una solicitud
backend-only en `privacy_requests/{requestId}` para exportar datos del usuario y
su contexto familiar activo. Si se envia `activeFamilyId`, valida que el usuario
sea miembro activo antes de registrar la solicitud y escribe auditoria familiar.

Input:

```ts
{
  activeFamilyId?: string | null;
}
```

Output:

```ts
{
  requestId: string;
  status: 'pending' | 'in_review' | 'completed' | 'rejected';
  type: 'data_export';
}
```

### `getMyPrivacyRequests`

Callable function. Requiere usuario autenticado. Devuelve las solicitudes de
privacidad conocidas para el usuario actual sin habilitar `list` directo sobre
`privacy_requests`.

Input: ninguno.

Output:

```ts
{
  requests: Array<{
    requestId: string;
    status: 'pending' | 'in_review' | 'completed' | 'rejected';
    type: 'account_deletion' | 'data_export';
  }>;
}
```

### `registerFamilyFile`

Callable function. Requiere usuario autenticado, rol `payer`, `coParent` o
`guardian`, y `essential_access` usable. El cliente sube primero el binario a
Firebase Storage; despues llama esta funcion para validar `storagePath`, tipo,
tamano y existencia del objeto antes de crear metadata en
`families/{familyId}/files/{fileId}` y auditoria `file.uploaded`.

Input:

```ts
{
  familyId: string;
  fileId: string;
  folder: 'receipts' | 'diary' | 'docs';
  displayName: string;
  contentType: string;
  size: number;
  storagePath: string;
}
```

Output:

```ts
{
  fileId: string;
  folder: 'receipts' | 'diary' | 'docs';
  displayName: string;
  contentType: string;
  size: number;
  storagePath: string;
}
```

### `requestAccountDeletion`

Callable function. Requiere usuario autenticado. Inicia una solicitud de
eliminacion de cuenta sin borrar automaticamente registros compartidos. Esto
permite revisar suscripciones, auditoria y datos familiares con mas de un adulto.

Input:

```ts
{
  activeFamilyId?: string | null;
}
```

Output:

```ts
{
  requestId: string;
  status: 'pending' | 'in_review' | 'completed' | 'rejected';
  type: 'account_deletion';
}
```

## Decision De Identidad Billing

Para el MVP, `event.app_user_id` debe ser el `familyId`. Esto permite que una sola suscripcion desbloquee toda la familia.

Cuando se inicialice RevenueCat en la app, el `appUserID` debe sincronizarse al `familyId` activo, no al UID individual del pagador.

Antes de comprar o restaurar, la app movil tambien envia atributos RevenueCat:

- `coparenting_family_id`
- `coparenting_purchaser_uid`
- `coparenting_purchaser_email`

`handleRevenueCatWebhook` usa `coparenting_purchaser_uid` para poblar
`payerUserId` si el usuario sigue siendo miembro activo de la familia. Si el
evento no trae un comprador valido, conserva el `payerUserId` existente.

## Seguridad

- El cliente ya no puede leer ni escribir `family_invites`.
- El cliente no puede modificar `families` ni `members` directamente; cambios
  de rol y bajas de adultos pasan por Cloud Functions auditadas.
- El cliente no puede escribir `subscriptions/current`.
- `grantEmulatorEssentialAccess` solo funciona bajo Firebase Emulators y no
  reemplaza el webhook RevenueCat para sandbox/stores reales.
- El cliente no puede escribir `children`; debe usar `createChildProfile`.
- El cliente no puede escribir `events` ni `expenses`; debe usar
  `createFamilyEvent` y `createFamilyExpense`.
- El cliente no puede escribir `agreement_requests`; debe usar
  `createAgreementRequest` y `respondToAgreementRequest`.
- El cliente no puede escribir `audit_entries`.
- El cliente no puede escribir metadata `files`; debe usar `registerFamilyFile`
  despues de subir a Storage.
- El cliente no puede escribir `privacy_requests`; solo inicia solicitudes por
  Cloud Functions.
- RevenueCat usa header de autorizacion configurado en dashboard; no hay firma `x-revenuecat-signature` oficial.

## Fuentes

- Firebase callable functions: https://firebase.google.com/docs/functions/callable
- Firebase HTTP functions: https://firebase.google.com/docs/functions/http-events
- Firebase Functions v2 HTTPS reference: https://firebase.google.com/docs/reference/functions/2nd-gen/node/firebase-functions.https
- RevenueCat webhook fields: https://www.revenuecat.com/docs/integrations/webhooks/event-types-and-fields
- RevenueCat webhook auth/header configuration: https://www.revenuecat.com/docs/api-v2
