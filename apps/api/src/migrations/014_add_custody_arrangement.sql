-- Migration 014: Custody Arrangement Configuration
-- Adds custody_arrangements and custody_change_requests tables

create table custody_arrangements (
  id                    uuid        primary key default gen_random_uuid(),
  family_id             uuid        not null references families(id) on delete cascade,
  arrangement_type      text        not null check (arrangement_type in ('alternating_weeks','fixed_days','5_2_2_5','custom','flexible')),
  config                jsonb       not null default '{}',
  expense_split_pct_a   smallint    not null default 50 check (expense_split_pct_a between 1 and 99),
  legal_basis           text        check (legal_basis in ('judicial','voluntary','informal')),
  status                text        not null default 'pending' check (status in ('pending','active','archived')),
  proposed_by_user_id   uuid        not null references users(id),
  confirmed_by_user_id  uuid        references users(id),
  proposed_at           timestamptz not null default now(),
  confirmed_at          timestamptz,
  archived_at           timestamptz
);

create unique index idx_custody_arrangements_one_active
  on custody_arrangements (family_id)
  where status = 'active';

create index idx_custody_arrangements_family_status
  on custody_arrangements (family_id, status);

create table custody_change_requests (
  id                       uuid        primary key default gen_random_uuid(),
  family_id                uuid        not null references families(id) on delete cascade,
  requested_by_user_id     uuid        not null references users(id),
  new_arrangement_type     text        not null check (new_arrangement_type in ('alternating_weeks','fixed_days','5_2_2_5','custom','flexible')),
  new_config               jsonb       not null default '{}',
  new_expense_split_pct_a  smallint    check (new_expense_split_pct_a between 1 and 99),
  new_legal_basis          text        check (new_legal_basis in ('judicial','voluntary','informal')),
  status                   text        not null default 'pending' check (status in ('pending','approved','rejected','cancelled')),
  responded_by_user_id     uuid        references users(id),
  created_at               timestamptz not null default now(),
  responded_at             timestamptz
);

create index idx_custody_change_requests_family_status
  on custody_change_requests (family_id, status);
