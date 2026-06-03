# CoParenting MX - Firebase MVP Schema

Este documento define el minimo backend para el MVP Esencial. La UI no debe decidir acceso por si sola; Firestore Rules y Cloud Functions deben proteger datos reales.

## Colecciones

### `users/{userId}`

Perfil privado del adulto autenticado.

```ts
{
  displayName: string;
  email: string;
  activeFamilyId?: string;
  photoURL?: string;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

### `families/{familyId}`

Espacio familiar compartido.

```ts
{
  name: string;
  createdByUserId: string;
  activeSubscriptionId?: string;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

### `families/{familyId}/members/{userId}`

Rol y permisos de cada adulto.

```ts
{
  role: 'payer' | 'coParent' | 'guardian' | 'viewer';
  displayName: string;
  invitedByUserId?: string;
  joinedAt?: Timestamp;
  isActive: boolean;
}
```

### `family_invites/{inviteCode}`

Codigo temporal para unir otro adulto a una familia. Debe generarse y aceptarse desde Cloud Functions para controlar expiracion, intentos y auditoria.

```ts
{
  familyId: string;
  createdByUserId: string;
  acceptedByUserId?: string;
  createdAt: Timestamp;
  acceptedAt?: Timestamp;
  expiresAt?: Timestamp;
  isActive: boolean;
}
```

Cuando un adulto acepta una invitacion, Cloud Functions consume el codigo y crea `families/{familyId}/members/{userId}`. El cliente no debe leer ni escribir `family_invites`.

### `families/{familyId}/children/{childId}`

Perfil del menor. En v1 no es una cuenta de usuario.
La app movil usa estos documentos como fuente real de seleccion de hijo activo.
El cliente no escribe esta coleccion directamente; usa Cloud Function
`createChildProfile` para crear perfiles adicionales con auditoria.

```ts
{
  displayName: string;
  birthDate?: string;
  avatarLabel?: string;
  isActive: boolean;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

### `families/{familyId}/events/{eventId}`

Calendario compartido.
El cliente no escribe esta coleccion directamente; usa Cloud Function
`createFamilyEvent` para registrar auditoria.

```ts
{
  childId: string;
  title: string;
  date: string;
  time?: string;
  location?: string;
  status: 'confirmed' | 'planning' | 'canceled';
  createdByUserId: string;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

### `families/{familyId}/expenses/{expenseId}`

Gastos compartidos en MXN.
El cliente no escribe esta coleccion directamente; usa Cloud Function
`createFamilyExpense` para registrar auditoria.

```ts
{
  childId: string;
  description: string;
  amountMXN: number;
  paidByUserId: string;
  status: 'pending' | 'settled' | 'disputed';
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

### `families/{familyId}/subscriptions/current`

Estado normalizado de acceso familiar.

```ts
{
  payerUserId: string;
  planId: 'essential_monthly' | 'plus_ia_monthly';
  status: 'trialing' | 'active' | 'past_due' | 'canceled' | 'expired';
  store: 'apple' | 'google' | 'revenuecat';
  currentPeriodEndsAt: Timestamp;
  entitlements: ('essential_access' | 'ai_access')[];
  updatedAt: Timestamp;
}
```

`payerUserId` se deriva del atributo RevenueCat
`coparenting_purchaser_uid` cuando el comprador es miembro activo. Eventos sin
comprador valido no deben borrar el payer previo.

### `families/{familyId}/agreement_requests/{agreementId}`

Centro de Acuerdos sin chat libre.
Las respuestas permitidas en v1 son cambios de estado estructurados:
`accepted`, `countered` o `declined`. Ninguna accion debe modificar calendario o
gastos sin confirmacion humana explicita.
El cliente no escribe esta coleccion directamente; usa Cloud Functions
`createAgreementRequest` y `respondToAgreementRequest` para registrar auditoria.

```ts
{
  childId: string;
  type: 'schedule_change' | 'expense_review' | 'document_request';
  title: string;
  description: string;
  createdByUserId: string;
  assignedToUserId: string;
  status: 'pending' | 'accepted' | 'countered' | 'declined';
  dueAt?: Timestamp;
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

### `families/{familyId}/files/{fileId}`

Metadata Firestore para archivos subidos a Storage. El binario vive en
`families/{familyId}/{folder}/{fileName}` dentro de Firebase Storage.
El cliente no escribe esta metadata directamente; la crea Cloud Function
`registerFamilyFile` despues de validar el objeto subido.

```ts
{
  contentType: string;
  createdAt: Timestamp;
  createdByUserId: string;
  displayName: string;
  folder: 'receipts' | 'diary' | 'docs';
  size: number;
  storagePath: string;
}
```

### `families/{familyId}/audit_entries/{auditId}`

Historial de acciones sensibles.

```ts
{
  actorUserId: string;
  action: string;
  resourceType: string;
  resourceId: string;
  createdAt: Timestamp;
  metadata?: Record<string, unknown>;
}
```

### `privacy_requests/{requestId}`

Cola backend-only para solicitudes de privacidad iniciadas desde la app.

```ts
{
  activeFamilyId?: string | null;
  createdAt: Timestamp;
  email?: string | null;
  source: 'mobile_app';
  status: 'pending' | 'in_review' | 'completed' | 'rejected';
  type: 'account_deletion' | 'data_export';
  updatedAt: Timestamp;
  userId: string;
}
```

## Reglas De Seguridad Requeridas

- Un usuario solo puede leer una familia si existe en `families/{familyId}/members/{userId}` con `isActive = true`.
- La familia y el miembro `payer` inicial se crean desde Cloud Functions, no
  desde el cliente.
- Los cambios de rol/estado de miembros son backend-only. El `payer` de rol o
  el `payerUserId` de la suscripcion puede usar Cloud Functions auditadas para
  cambiar roles no-payer o desactivar adultos autorizados.
- Los perfiles de hijos son backend-only para escritura; solo `payer`,
  `coParent` y `guardian` con `essential_access` usable pueden crear perfiles
  mediante Cloud Function.
- Eventos y gastos son backend-only para escritura; las acciones deben pasar por
  Cloud Functions con auditoria.
- Las solicitudes del Centro de Acuerdos son backend-only para escritura; las
  acciones deben pasar por Cloud Functions con auditoria.
- La metadata de archivos familiares es backend-only. Solo
  `registerFamilyFile` debe crearla tras validar rol gestor, `essential_access`,
  path, tipo, tamano y existencia del objeto en Storage.
- `viewer` solo puede leer recursos permitidos.
- `family_invites` no expone datos al cliente. La validacion de codigo ocurre en Cloud Functions.
- Los codigos de invitacion deben expirar y limitar intentos antes de beta.
- `subscriptions/current` solo debe actualizarse desde backend confiable, no desde cliente.
- `audit_entries` debe ser append-only desde backend o funciones controladas.
- `privacy_requests` debe escribirse solo desde Cloud Functions; el usuario solo
  puede leer su propia solicitud por folio.
- Storage debe validar `familyId`, `essential_access`, tipo de archivo y tamano maximo.
- Storage debe aceptar solo `receipts`, `diary` y `docs`, con imagenes o PDF de
  menos de 10 MB.

## Cloud Functions Minimas

- `createFamilySpace`: crea familia, miembro `payer` y primer hijo opcional.
- `createInviteCode`: genera codigo de invitacion con expiracion.
- `acceptInviteCode`: une co-padre/tutor a una familia.
- `createChildProfile`: crea perfil adicional de hijo y auditoria.
- `updateFamilyMemberRole`: cambia rol de adulto no-payer con auditoria.
- `deactivateFamilyMember`: desactiva adulto no-payer con auditoria.
- `handleRevenueCatWebhook`: normaliza billing y actualiza `subscriptions/current`.
- `createFamilyEvent`: crea evento y auditoria.
- `createFamilyExpense`: crea gasto y auditoria.
- `createAgreementRequest`: crea solicitud estructurada y auditoria.
- `respondToAgreementRequest`: responde solicitud pendiente y auditoria.
- `requestDataExport`: registra solicitud de exportacion de datos.
- `requestAccountDeletion`: registra solicitud de eliminacion de cuenta.
- `registerFamilyFile`: registra metadata y auditoria de archivo familiar ya
  subido a Storage.
- `writeAuditEntry`: registra acciones sensibles.

## Indices Iniciales

- `agreement_requests`: `childId`, `status`, `dueAt`.
- `children`: `isActive`.
- `audit_entries`: `createdAt`.
