-- ============================================================
-- NO APLICAR. PROPUESTA DE DISENO (2026-12-22). No ejecutar en ningun entorno
-- sin autorizacion de Cesar, respaldo previo y revision.
-- ============================================================
BEGIN;

-- 1) Acuerdo fijado
ALTER TABLE families
  ADD COLUMN IF NOT EXISTS pinned_message_id uuid REFERENCES chat_messages(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS pinned_by_user_id uuid REFERENCES users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS pinned_at timestamptz;

-- 2) Invitaciones (solo hash del codigo)
CREATE TABLE IF NOT EXISTS family_invitations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  family_id uuid NOT NULL REFERENCES families(id) ON DELETE CASCADE,
  created_by_user_id uuid NOT NULL REFERENCES users(id),
  code_hash text NOT NULL,
  status text NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending','accepted','revoked','expired')),
  expires_at timestamptz,
  accepted_by_user_id uuid REFERENCES users(id),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS family_invitations_family_status_idx
  ON family_invitations (family_id, status);

-- 3) Hora de intercambio (NULL = sin hora registrada)
ALTER TABLE custody_regimes
  ADD COLUMN IF NOT EXISTS handover_time time,
  ADD COLUMN IF NOT EXISTS handover_place text;

-- (RLS: replicar politica por family_id de las tablas existentes antes de aplicar)

COMMIT;

-- ROLLBACK DEL DISENO (ejecutar solo si se aplico y hay que revertir):
-- BEGIN;
--   ALTER TABLE custody_regimes DROP COLUMN IF EXISTS handover_place, DROP COLUMN IF EXISTS handover_time;
--   DROP TABLE IF EXISTS family_invitations;
--   ALTER TABLE families DROP COLUMN IF EXISTS pinned_at, DROP COLUMN IF EXISTS pinned_by_user_id, DROP COLUMN IF EXISTS pinned_message_id;
-- COMMIT;
