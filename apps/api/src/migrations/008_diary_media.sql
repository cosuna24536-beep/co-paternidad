-- Add media_file_id to diary_posts table
ALTER TABLE diary_posts 
ADD COLUMN IF NOT EXISTS media_file_id UUID REFERENCES family_files(id) ON DELETE SET NULL;
