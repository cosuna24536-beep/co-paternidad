-- Migración 017: Solicitudes de Intercambio de Custodia y Check-in de Entrega y Recepción

-- 1. Soporte para activación opcional de Check-in en Ajustes de Familia
ALTER TABLE families ADD COLUMN IF NOT EXISTS custody_checkin_enabled BOOLEAN NOT NULL DEFAULT false;

-- 2. Tabla de Solicitudes de Intercambio de Días (Swap & Reschedule)
CREATE TABLE IF NOT EXISTS custody_swap_requests (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    requester_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    original_date DATE NOT NULL,
    proposed_date DATE,
    reason TEXT,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'rejected', 'counter_proposed', 'expired', 'cancelled')),
    counter_date DATE,
    counter_reason TEXT,
    responded_by_id UUID REFERENCES users(id) ON DELETE SET NULL,
    responded_at TIMESTAMPTZ,
    expires_at TIMESTAMPTZ NOT NULL,
    agreement_hash VARCHAR(64),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_custody_swap_family_status ON custody_swap_requests(family_id, status);
CREATE INDEX IF NOT EXISTS idx_custody_swap_original_date ON custody_swap_requests(family_id, original_date);
CREATE INDEX IF NOT EXISTS idx_custody_swap_expires_at ON custody_swap_requests(expires_at);

-- 3. Tabla de Check-in de Entrega y Recepción (Pick-up / Drop-off)
CREATE TABLE IF NOT EXISTS custody_checkins (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    checkin_type TEXT NOT NULL DEFAULT 'arrival' CHECK (checkin_type IN ('arrival', 'departure', 'handover')),
    checkin_time TIMESTAMPTZ NOT NULL DEFAULT now(),
    note TEXT,
    confirmed_by_id UUID REFERENCES users(id) ON DELETE SET NULL,
    confirmed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_custody_checkins_family ON custody_checkins(family_id, created_at DESC);

