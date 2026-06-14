-- Módulo de Expediente Médico

-- Alergias del niño
create table if not exists medical_allergies (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid not null references children(id) on delete cascade,
  name text not null,
  notes text,
  severity text check (severity in ('leve', 'moderada', 'grave')) default 'leve',
  created_by_user_id uuid references users(id),
  created_at timestamptz not null default now()
);

-- Vacunas / Cartilla
create table if not exists medical_vaccines (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid not null references children(id) on delete cascade,
  vaccine_name text not null,
  applied_date date,
  next_dose_date date,
  notes text,
  created_by_user_id uuid references users(id),
  created_at timestamptz not null default now()
);

-- Recetas y citas médicas
create table if not exists medical_records (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid not null references children(id) on delete cascade,
  record_type text check (record_type in ('receta', 'cita', 'diagnostico', 'otro')) default 'otro',
  title text not null,
  description text,
  doctor_name text,
  record_date date not null default current_date,
  created_by_user_id uuid references users(id),
  created_at timestamptz not null default now()
);
