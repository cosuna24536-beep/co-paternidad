-- Migración 021: Foto de perfil de usuario (Google Avatar)
ALTER TABLE users ADD COLUMN IF NOT EXISTS photo_url TEXT;
