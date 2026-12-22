# Diseno de migracion 030 - NO APLICAR (solo diseno, 2026-12-22)

Cubre tres pendientes del cliente: acuerdo fijado sincronizado, invitaciones pendientes y hora de intercambio. No se aplico nada ni se cambio el servidor. SQL propuesto: `propuesta_030_pinned_invites_handover.sql` (marcado NO APLICAR).

## 1. Acuerdo fijado (hoy LOCAL por dispositivo)
- Esquema: `families.pinned_message_id uuid NULL REFERENCES chat_messages(id) ON DELETE SET NULL`, `pinned_by_user_id`, `pinned_at`.
- Una fijacion por familia (reemplaza la anterior). API: `PUT/DELETE /families/:id/chat/pinned`, y `GET /families/:id` expone `pinnedMessage`. Auditoria `chat.pinned`.
- Compatibilidad: columnas NULL; cliente actual sigue con estado local si el campo no llega. Migrar al fijar localmente: opcional, no automatico.

## 2. Invitaciones pendientes (hoy derivadas de miembros < 2)
- Esquema: tabla `family_invitations(id, family_id, created_by_user_id, code_hash, status pending|accepted|revoked|expired, expires_at, accepted_by_user_id, created_at)`; guardar solo hash del codigo.
- API: `GET /families/:id/invitations` (solo estado, sin codigo en claro), revocar. Reutilizar el flujo de codigo actual sin cambiar el contrato de `join`.
- Compatibilidad: invitaciones existentes sin fila se siguen aceptando por el camino actual; la tabla es aditiva.
- RLS: politica por `family_id` igual que las 30 tablas actuales (contexto por transaccion).

## 3. Hora de intercambio (hoy solo si hay evento tipo entrega con hora)
- Esquema: `custody_regimes.handover_time time NULL`, `handover_place text NULL` (o por `config`). Por hijo opcional dentro de `config.child_patterns`.
- API: `PATCH` de regimen acepta `handoverTime`; `GET custody` lo devuelve. El notificador de turno (`shiftNotifier.ts`) usaria la hora si existe.
- Compatibilidad: NULL = comportamiento actual ("sin hora registrada").

## Rollback del diseno
Cada cambio es aditivo (columnas NULL / tabla nueva). Rollback: `ALTER TABLE ... DROP COLUMN` / `DROP TABLE family_invitations` (ver bloque ROLLBACK del SQL). Antes de aplicar: dump previo, aplicar con `psql -1 -v ON_ERROR_STOP=1`, registrar en `_schema_migrations`, desplegar API compatible primero (ignora campos nuevos) y luego migrar.

## Riesgos
- Privacidad de menores: el mensaje fijado puede contener datos sensibles; visible solo a miembros (RLS).
- Codigos de invitacion: nunca en claro en listados ni auditoria.
- `ON DELETE SET NULL` en pinned evita bloquear borrado de mensajes.
- Hora de intercambio cambia el aviso de turno: probar con familia de prueba antes de produccion.
- Requiere autorizacion de Cesar y respaldo previo; fuera del alcance de esta tanda.
