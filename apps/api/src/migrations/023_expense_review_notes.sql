-- Migration 023: fecha de compra, notas, privado, aprobacion/rechazo y solicitud de comprobante
ALTER TABLE expenses
  ADD COLUMN IF NOT EXISTS purchase_date DATE,
  ADD COLUMN IF NOT EXISTS notes TEXT,
  ADD COLUMN IF NOT EXISTS is_private BOOLEAN NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS approval_status TEXT NOT NULL DEFAULT 'open',
  ADD COLUMN IF NOT EXISTS reviewed_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS reviewed_at TIMESTAMP WITH TIME ZONE,
  ADD COLUMN IF NOT EXISTS reject_reason TEXT,
  ADD COLUMN IF NOT EXISTS receipt_requested_at TIMESTAMP WITH TIME ZONE;
ALTER TABLE expenses
  DROP CONSTRAINT IF EXISTS expenses_approval_status_check;
ALTER TABLE expenses
  ADD CONSTRAINT expenses_approval_status_check
  CHECK (approval_status IN ('open', 'approved', 'rejected', 'suggested'));
