-- Módulo Escolar
create table if not exists school_announcements (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid not null references children(id) on delete cascade,
  category text check (category in ('circular', 'calificacion', 'pago', 'otro')) default 'otro',
  title text not null,
  description text,
  event_date date,
  amount_mxn numeric(10,2),
  status text check (status in ('pendiente', 'pagado', 'visto')) default 'pendiente',
  created_by_user_id uuid references users(id),
  created_at timestamptz not null default now()
);

-- Módulo Documentos Legales
create table if not exists legal_documents (
  id uuid primary key default gen_random_uuid(),
  family_id uuid not null references families(id) on delete cascade,
  child_id uuid references children(id) on delete cascade,
  doc_type text check (doc_type in ('acta_nacimiento', 'pasaporte', 'seguro', 'convenio', 'otro')) default 'otro',
  title text not null,
  description text,
  expiry_date date,
  file_url text,
  created_by_user_id uuid references users(id),
  created_at timestamptz not null default now()
);
