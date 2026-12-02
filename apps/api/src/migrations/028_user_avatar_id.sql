-- Migración 028: Avatar explícito elegido por el usuario (evita asignación aleatoria por paridad)
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS avatar_id TEXT;
