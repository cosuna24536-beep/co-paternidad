-- P1 2026-12-20: restablecimiento de contraseña real + Row Level Security.
-- La API conecta como coparenting_app (NOSUPERUSER, NOBYPASSRLS, solo DML);
-- el rol dueño coparenting queda para migraciones/administración.
-- El contexto lo fija la API por transacción: app.user_id (sesión) o
-- app.system='1' (flujos fijos sin sesión: login, registro, webhook, avisos).

alter table users
  add column if not exists auth_version integer not null default 0;

create table if not exists password_reset_tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  token_hash text not null unique,
  expires_at timestamptz not null,
  used_at timestamptz,
  requested_ip text,
  created_at timestamptz not null default now()
);

create index if not exists password_reset_tokens_user_idx
  on password_reset_tokens (user_id, created_at desc);

-- Funciones de contexto. SECURITY DEFINER (dueño: coparenting) para consultar
-- membresías sin recursión de políticas; solo devuelven booleanos/ids.
create or replace function app_current_user_id() returns uuid
language sql stable security definer set search_path = public, pg_temp as $$
  select nullif(current_setting('app.user_id', true), '')::uuid
$$;

create or replace function app_is_system() returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce(current_setting('app.system', true), '') = '1'
$$;

create or replace function app_is_family_member(target_family_id uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (
    select 1 from family_members
    where family_id = target_family_id
      and user_id = app_current_user_id()
      and is_active = true
  )
$$;

create or replace function app_shares_family(target_user_id uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select exists (
    select 1
    from family_members mine
    join family_members theirs on theirs.family_id = mine.family_id
    where mine.user_id = app_current_user_id()
      and mine.is_active = true
      and theirs.user_id = target_user_id
      and theirs.is_active = true
  )
$$;

revoke all on function app_current_user_id() from public;
revoke all on function app_is_system() from public;
revoke all on function app_is_family_member(uuid) from public;
revoke all on function app_shares_family(uuid) from public;
grant execute on function app_current_user_id() to coparenting_app;
grant execute on function app_is_system() to coparenting_app;
grant execute on function app_is_family_member(uuid) to coparenting_app;
grant execute on function app_shares_family(uuid) to coparenting_app;

-- Tablas por familia: acceso solo a miembros activos de esa familia.
do $$
declare
  family_table text;
begin
  foreach family_table in array array[
    'agreement_requests', 'audit_entries', 'chat_messages',
    'child_growth_metrics', 'children', 'custody_arrangements',
    'custody_change_requests', 'custody_checkins', 'custody_holiday_periods',
    'custody_swap_requests', 'diary_posts', 'events', 'expenses',
    'family_files', 'family_invites', 'family_tasks', 'legal_documents',
    'medical_allergies', 'medical_records', 'medical_vaccines',
    'school_announcements', 'subscriptions'
  ]
  loop
    execute format('alter table %I enable row level security', family_table);
    execute format('drop policy if exists family_member_access on %I', family_table);
    execute format(
      'create policy family_member_access on %I
         using (app_is_system() or app_is_family_member(family_id))
         with check (app_is_system() or app_is_family_member(family_id))',
      family_table
    );
  end loop;
end $$;

alter table families enable row level security;
drop policy if exists family_access on families;
create policy family_access on families
  using (
    app_is_system()
    or created_by_user_id = app_current_user_id()
    or app_is_family_member(id)
  )
  with check (
    app_is_system()
    or created_by_user_id = app_current_user_id()
    or app_is_family_member(id)
  );

alter table family_members enable row level security;
drop policy if exists family_member_rows on family_members;
create policy family_member_rows on family_members
  using (
    app_is_system()
    or user_id = app_current_user_id()
    or app_is_family_member(family_id)
  )
  with check (
    app_is_system()
    or user_id = app_current_user_id()
    or app_is_family_member(family_id)
  );

alter table users enable row level security;
drop policy if exists user_access on users;
create policy user_access on users
  using (
    app_is_system()
    or id = app_current_user_id()
    or app_shares_family(id)
  )
  with check (
    app_is_system()
    or id = app_current_user_id()
  );

-- Tablas personales: solo el dueño de la fila.
do $$
declare
  personal_table text;
begin
  foreach personal_table in array array[
    'device_auth_challenges', 'privacy_requests', 'user_devices'
  ]
  loop
    execute format('alter table %I enable row level security', personal_table);
    execute format('drop policy if exists own_rows on %I', personal_table);
    execute format(
      'create policy own_rows on %I
         using (app_is_system() or user_id = app_current_user_id())
         with check (app_is_system() or user_id = app_current_user_id())',
      personal_table
    );
  end loop;
end $$;

-- Tokens de restablecimiento: solo el flujo de autenticación (system).
alter table password_reset_tokens enable row level security;
drop policy if exists system_only on password_reset_tokens;
create policy system_only on password_reset_tokens
  using (app_is_system())
  with check (app_is_system());

-- Control de migraciones: sin acceso para el rol de aplicación.
alter table _schema_migrations enable row level security;

-- Privilegios mínimos del rol de aplicación: DML, sin DDL ni propiedad.
grant connect on database coparenting to coparenting_app;
grant usage on schema public to coparenting_app;
revoke all on all tables in schema public from coparenting_app;
grant select, insert, update, delete on all tables in schema public to coparenting_app;
revoke all on table _schema_migrations from coparenting_app;
grant usage, select on all sequences in schema public to coparenting_app;

alter default privileges for role coparenting in schema public
  grant select, insert, update, delete on tables to coparenting_app;
alter default privileges for role coparenting in schema public
  grant usage, select on sequences to coparenting_app;
