-- Migration 022: categoria opcional y fecha limite opcional en gastos
ALTER TABLE expenses
  ADD COLUMN IF NOT EXISTS category TEXT,
  ADD COLUMN IF NOT EXISTS due_date DATE;
