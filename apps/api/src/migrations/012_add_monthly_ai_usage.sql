-- Cupos mensuales de IA para Esencial (10) y Plus (25).
alter table subscriptions
  add column if not exists ai_monthly_usage integer not null default 0,
  add column if not exists ai_usage_period_start date;
