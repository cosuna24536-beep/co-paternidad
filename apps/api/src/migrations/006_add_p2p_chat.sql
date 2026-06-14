-- Módulo Chat P2P
create table if not exists chat_messages (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  sender_user_id uuid not null references users(id),
  content text not null,
  is_read boolean not null default false,
  created_at timestamptz not null default now()
);
