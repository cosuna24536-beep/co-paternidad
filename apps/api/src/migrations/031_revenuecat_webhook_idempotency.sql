-- Evita que un webhook de RevenueCat reenviado/duplicado (replay) con un evento
-- mas viejo sobrescriba el estado de suscripcion actual con datos desactualizados.
alter table subscriptions
  add column if not exists revenuecat_event_id text,
  add column if not exists revenuecat_event_timestamp_ms bigint;
