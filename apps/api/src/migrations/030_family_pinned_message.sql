-- 030 (2026-12-26): mensaje fijado del chat sincronizado por familia.
-- Solo columnas en families. Sin BEGIN/COMMIT: el runner (migrate.ts) ya envuelve en transaccion.
-- FK sin accion ON DELETE (NO ACTION): un SET NULL parcial violaria el CHECK todo-o-nada.
-- Ningun codigo borra mensajes ni usuarios; el borrado de familia se resuelve por cascada.
-- Pertenencia del mensaje a la familia: validada en la API (FK compuesta exigiria tocar chat_messages).
ALTER TABLE families
  ADD COLUMN IF NOT EXISTS pinned_message_id uuid REFERENCES chat_messages(id),
  ADD COLUMN IF NOT EXISTS pinned_by_user_id uuid REFERENCES users(id),
  ADD COLUMN IF NOT EXISTS pinned_at timestamptz;

ALTER TABLE families DROP CONSTRAINT IF EXISTS families_pinned_all_or_none;
ALTER TABLE families ADD CONSTRAINT families_pinned_all_or_none CHECK (
  (pinned_message_id IS NULL AND pinned_by_user_id IS NULL AND pinned_at IS NULL)
  OR (pinned_message_id IS NOT NULL AND pinned_by_user_id IS NOT NULL AND pinned_at IS NOT NULL)
);

CREATE INDEX IF NOT EXISTS families_pinned_message_idx ON families (pinned_message_id);
