-- Migration 025: tipo de evento explicito (antes la app lo deducia del titulo)
ALTER TABLE events
  ADD COLUMN IF NOT EXISTS event_type TEXT;
ALTER TABLE events
  DROP CONSTRAINT IF EXISTS events_event_type_check;
ALTER TABLE events
  ADD CONSTRAINT events_event_type_check CHECK (event_type IS NULL OR event_type IN ('custodia', 'visita', 'entrega', 'evento'));
