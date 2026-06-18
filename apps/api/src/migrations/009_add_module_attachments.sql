ALTER TABLE medical_records
  ADD COLUMN IF NOT EXISTS attachment_file_id UUID REFERENCES family_files(id) ON DELETE SET NULL;

ALTER TABLE school_announcements
  ADD COLUMN IF NOT EXISTS attachment_file_id UUID REFERENCES family_files(id) ON DELETE SET NULL;

ALTER TABLE legal_documents
  ADD COLUMN IF NOT EXISTS attachment_file_id UUID REFERENCES family_files(id) ON DELETE SET NULL;
