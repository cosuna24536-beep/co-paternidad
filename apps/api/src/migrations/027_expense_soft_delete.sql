-- Migration 027: soft-delete de gastos (solo quien lo registro, solo mientras no haya sido
-- revisado/liquidado por el otro padre; ver server.ts DELETE /expenses/:id)
ALTER TABLE expenses
  ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMP WITH TIME ZONE,
  ADD COLUMN IF NOT EXISTS deleted_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL;
