create table if not exists diary_posts (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  author_name text not null,
  content text not null,
  image_url text,
  avatar_url text,
  created_by_user_id uuid not null references users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists diary_posts_family_id_created_at_idx on diary_posts(family_id, created_at desc);
