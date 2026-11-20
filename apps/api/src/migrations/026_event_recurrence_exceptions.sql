-- Migration 026: excepciones de eventos repetidos (cancelar solo un dia de la serie)
ALTER TABLE events
  ADD COLUMN IF NOT EXISTS recurrence_exceptions TEXT[] NOT NULL DEFAULT '{}';
