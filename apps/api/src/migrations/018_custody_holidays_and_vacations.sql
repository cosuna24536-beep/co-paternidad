-- Migración 018: Periodos de vacaciones y días festivos con prioridad de custodia
CREATE TABLE IF NOT EXISTS custody_holiday_periods (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    name VARCHAR(120) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    assigned_to VARCHAR(50) NOT NULL DEFAULT 'parentA', -- 'parentA', 'parentB', 'even_a_odd_b', 'even_b_odd_a'
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_custody_holidays_family ON custody_holiday_periods(family_id);
CREATE INDEX IF NOT EXISTS idx_custody_holidays_dates ON custody_holiday_periods(family_id, start_date, end_date);

