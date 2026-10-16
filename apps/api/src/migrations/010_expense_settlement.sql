-- Migration 010: Expense settlement support
ALTER TABLE expenses
  ADD COLUMN IF NOT EXISTS settled_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS settled_at TIMESTAMP WITH TIME ZONE,
  ADD COLUMN IF NOT EXISTS settlement_evidence_file_id UUID REFERENCES family_files(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS settlement_notes TEXT;
