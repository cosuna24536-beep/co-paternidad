create extension if not exists pgcrypto;

do $$
begin
  create type family_role as enum ('payer', 'coParent', 'guardian', 'viewer');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type subscription_status as enum ('trialing', 'active', 'past_due', 'canceled', 'expired', 'none');
exception
  when duplicate_object then null;
end $$;

do $$
begin
  create type family_file_folder as enum ('receipts', 'diary', 'docs');
exception
  when duplicate_object then null;
end $$;

create table if not exists users (
  id uuid primary key default gen_random_uuid(),
  email text not null unique,
  password_hash text not null,
  display_name text not null,
  active_family_id uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists families (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  created_by_user_id uuid not null references users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table users
  drop constraint if exists users_active_family_id_fkey,
  add constraint users_active_family_id_fkey
    foreign key (active_family_id) references families(id) on delete set null;

create table if not exists family_members (
  family_id uuid not null references families(id) on delete cascade,
  user_id uuid not null references users(id) on delete cascade,
  role family_role not null,
  display_name text not null,
  invited_by_user_id uuid references users(id),
  invite_code text,
  joined_at timestamptz not null default now(),
  deactivated_at timestamptz,
  deactivated_by_user_id uuid references users(id),
  is_active boolean not null default true,
  updated_at timestamptz not null default now(),
  primary key (family_id, user_id)
);

create table if not exists children (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  display_name text not null,
  birth_date date,
  avatar_label text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists family_invites (
  code text primary key,
  family_id uuid not null references families(id) on delete cascade,
  created_by_user_id uuid not null references users(id),
  accepted_by_user_id uuid references users(id),
  created_at timestamptz not null default now(),
  accepted_at timestamptz,
  expires_at timestamptz not null,
  is_active boolean not null default true
);

create table if not exists subscriptions (
  family_id uuid primary key references families(id) on delete cascade,
  payer_user_id uuid references users(id),
  plan_id text,
  status subscription_status not null default 'none',
  store text,
  current_period_ends_at timestamptz,
  entitlements text[] not null default '{}',
  revenuecat_event_type text,
  revenuecat_product_id text,
  updated_at timestamptz not null default now()
);

create table if not exists events (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid not null references children(id) on delete restrict,
  title text not null,
  event_date date not null,
  event_time text,
  location text,
  status text not null default 'confirmed',
  created_by_user_id uuid not null references users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists expenses (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid not null references children(id) on delete restrict,
  description text not null,
  amount_mxn numeric(12, 2) not null,
  paid_by_user_id uuid not null references users(id),
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists agreement_requests (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid not null references children(id) on delete restrict,
  type text not null,
  title text not null,
  description text not null,
  created_by_user_id uuid not null references users(id),
  assigned_to_user_id uuid not null references users(id),
  status text not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists family_files (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  folder family_file_folder not null,
  display_name text not null,
  content_type text not null,
  size_bytes integer not null,
  storage_path text not null unique,
  created_by_user_id uuid not null references users(id),
  created_at timestamptz not null default now()
);

create table if not exists privacy_requests (
  id text primary key,
  user_id uuid not null references users(id) on delete cascade,
  active_family_id uuid references families(id) on delete set null,
  email text,
  type text not null,
  status text not null default 'pending',
  source text not null default 'mobile_app',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists audit_entries (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  actor_user_id uuid not null references users(id),
  action text not null,
  resource_type text not null,
  resource_id text not null,
  metadata jsonb not null default '{}',
  created_at timestamptz not null default now()
);

create index if not exists family_members_user_id_idx on family_members(user_id);
create index if not exists children_family_id_created_at_idx on children(family_id, created_at);
create index if not exists events_family_id_created_at_idx on events(family_id, created_at desc);
create index if not exists expenses_family_id_created_at_idx on expenses(family_id, created_at desc);
create index if not exists agreement_requests_family_id_created_at_idx on agreement_requests(family_id, created_at desc);
create index if not exists family_files_family_id_created_at_idx on family_files(family_id, created_at desc);
create index if not exists audit_entries_family_id_created_at_idx on audit_entries(family_id, created_at desc);
