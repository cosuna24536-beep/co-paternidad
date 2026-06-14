alter table users add column if not exists google_id text unique;
alter table users alter column password_hash drop not null;
