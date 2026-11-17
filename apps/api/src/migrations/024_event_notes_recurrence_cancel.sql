-- Migration 024: notas, repeticion y cancelacion de eventos del calendario (Fase 2)
ALTER TABLE events
  ADD COLUMN IF NOT EXISTS notes TEXT,
  ADD COLUMN IF NOT EXISTS recurrence TEXT,
  ADD COLUMN IF NOT EXISTS cancelled_at TIMESTAMP WITH TIME ZONE,
  ADD COLUMN IF NOT EXISTS cancelled_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS cancel_reason TEXT;
ALTER TABLE events
  DROP CONSTRAINT IF EXISTS events_recurrence_check;
ALTER TABLE events
  ADD CONSTRAINT events_recurrence_check CHECK (recurrence IS NULL OR recurrence IN ('weekly', 'biweekly', 'monthly'));
