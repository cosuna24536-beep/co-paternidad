-- Migración 020: Historial y métricas de crecimiento infantil (peso y estatura)
CREATE TABLE IF NOT EXISTS child_growth_metrics (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    child_id UUID NOT NULL REFERENCES children(id) ON DELETE CASCADE,
    measurement_date DATE NOT NULL DEFAULT CURRENT_DATE,
    height_cm NUMERIC(5, 2), -- Ej: 92.50 cm
    weight_kg NUMERIC(5, 2), -- Ej: 14.20 kg
    head_circumference_cm NUMERIC(5, 2), -- Opcional: percentil cefálico
    notes TEXT,
    created_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_growth_metrics_child ON child_growth_metrics(child_id, measurement_date DESC);
CREATE INDEX IF NOT EXISTS idx_growth_metrics_family ON child_growth_metrics(family_id);
