-- Add evidence_file_id to expenses table
ALTER TABLE expenses 
ADD COLUMN evidence_file_id UUID REFERENCES family_files(id) ON DELETE SET NULL;
