-- Límite no renovable de 10 consultas de prueba para IA durante el trial
alter table subscriptions add column if not exists ai_trial_usage integer not null default 0;
