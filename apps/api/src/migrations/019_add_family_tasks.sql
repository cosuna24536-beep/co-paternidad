-- Migración 019: Tareas compartidas y checklist familiar
CREATE TABLE IF NOT EXISTS family_tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    family_id UUID NOT NULL REFERENCES families(id) ON DELETE CASCADE,
    child_id UUID REFERENCES children(id) ON DELETE SET NULL,
    title VARCHAR(180) NOT NULL,
    description TEXT,
    category VARCHAR(50) NOT NULL DEFAULT 'general', -- 'general', 'tramites', 'escuela', 'salud', 'compras'
    priority VARCHAR(20) NOT NULL DEFAULT 'medium',   -- 'low', 'medium', 'high'
    status VARCHAR(20) NOT NULL DEFAULT 'pending',     -- 'pending', 'completed'
    due_date DATE,
    assigned_to_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    created_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    completed_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    completed_at TIMESTAMP WITH TIME ZONE,
    checklist JSONB DEFAULT '[]'::jsonb,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_family_tasks_family ON family_tasks(family_id);
CREATE INDEX IF NOT EXISTS idx_family_tasks_status ON family_tasks(family_id, status);
CREATE INDEX IF NOT EXISTS idx_family_tasks_due_date ON family_tasks(family_id, due_date);
