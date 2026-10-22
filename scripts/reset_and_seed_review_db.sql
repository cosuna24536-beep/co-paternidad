-- ============================================================================
-- SCRIPT DE LIMPIEZA TOTAL Y PREPARACIÓN PARA REVISIÓN DE GOOGLE PLAY STORE
-- CoParenting MX
-- ============================================================================

BEGIN;

-- 1. LIMPIEZA TOTAL DE LA BASE DE DATOS
TRUNCATE TABLE 
  agreement_requests,
  audit_entries,
  chat_messages,
  children,
  diary_posts,
  events,
  expenses,
  family_files,
  family_invites,
  family_members,
  legal_documents,
  medical_allergies,
  medical_records,
  medical_vaccines,
  privacy_requests,
  school_announcements,
  subscriptions,
  families,
  users
CASCADE;

-- 2. CONSTANTES DE IDENTIFICADORES PARA LA CUENTA DEMO DE REVISIÓN
-- Usuario: google.reviewer@coparenting.mx
-- Pass: DemoReviewer2026!
-- Hash bcrypt 12 verificado: $2b$12$UVYdVOf6C8EfldgSIemxKOR8cs7rqe6lyVHYVvnAZPczHCBBBxOde
DO $$
DECLARE
  v_user_id UUID := '8c7ba972-fd9e-4a54-9fc6-1cf6d4da38a2';
  v_family_id UUID := 'd2526f72-1c2c-4212-b10c-6321a5072cd5';
  v_child_id UUID := 'e2c0f2e7-60d2-4cb1-81f8-11247b1c941c';
  v_pass_hash TEXT := '$2b$12$UVYdVOf6C8EfldgSIemxKOR8cs7rqe6lyVHYVvnAZPczHCBBBxOde';
BEGIN

  -- 2.1 Crear Usuario Revisor (inicialmente con active_family_id NULL)
  INSERT INTO users (
    id,
    email,
    password_hash,
    display_name,
    active_family_id,
    created_at,
    updated_at
  ) VALUES (
    v_user_id,
    'google.reviewer@coparenting.mx',
    v_pass_hash,
    'Evaluador Google Play',
    NULL,
    NOW(),
    NOW()
  );

  -- 2.2 Crear Familia Demo
  INSERT INTO families (
    id,
    name,
    created_by_user_id,
    created_at,
    updated_at
  ) VALUES (
    v_family_id,
    'Familia Demo',
    v_user_id,
    NOW(),
    NOW()
  );

  -- 2.2.1 Enlazar active_family_id en Usuario Revisor
  UPDATE users 
  SET active_family_id = v_family_id, updated_at = NOW() 
  WHERE id = v_user_id;

  -- 2.3 Crear Miembro Administrador de Familia (Payer)
  INSERT INTO family_members (
    family_id,
    user_id,
    role,
    display_name,
    joined_at,
    is_active
  ) VALUES (
    v_family_id,
    v_user_id,
    'payer',
    'Evaluador Google Play',
    NOW(),
    TRUE
  );

  -- 2.4 Crear Hijo/a Mateo
  INSERT INTO children (
    id,
    family_id,
    display_name,
    birth_date,
    avatar_label,
    is_active,
    created_at,
    updated_at
  ) VALUES (
    v_child_id,
    v_family_id,
    'Mateo',
    '2019-06-15',
    'M',
    TRUE,
    NOW(),
    NOW()
  );

  -- 2.5 Eventos de Calendario Sincronizado
  INSERT INTO events (
    id,
    family_id,
    child_id,
    title,
    event_date,
    event_time,
    location,
    status,
    created_by_user_id,
    created_at,
    updated_at
  ) VALUES 
  (
    'b1b216c3-31cd-477e-b21a-148c338159e6',
    v_family_id,
    v_child_id,
    'Cita con el Pediatra',
    '2026-10-25',
    '10:00',
    'Hospital Infantil Ángeles',
    'confirmed',
    v_user_id,
    NOW(),
    NOW()
  ),
  (
    'e0eaa4f8-f165-4bcd-92d7-4c5d19df157b',
    v_family_id,
    v_child_id,
    'Festival Escolar de Música',
    '2026-10-30',
    '09:00',
    'Colegio Bilingüe',
    'confirmed',
    v_user_id,
    NOW(),
    NOW()
  ),
  (
    'c3f912a4-56e8-48b9-87c1-29d3810f745e',
    v_family_id,
    v_child_id,
    'Fin de Semana de Custodia',
    '2026-11-01',
    '18:00',
    'Entrega Domicilio Familiar',
    'confirmed',
    v_user_id,
    NOW(),
    NOW()
  );

  -- 2.6 Gastos de Crianza Compartida
  INSERT INTO expenses (
    id,
    family_id,
    child_id,
    description,
    amount_mxn,
    paid_by_user_id,
    status,
    created_at,
    updated_at
  ) VALUES 
  (
    '6321fb58-4342-476e-97cc-e94cf79e9a58',
    v_family_id,
    v_child_id,
    'Uniformes y calzado escolar',
    1450.00,
    v_user_id,
    'pending',
    NOW(),
    NOW()
  ),
  (
    'a4d92e10-18bc-4672-8f90-87e2469b02a1',
    v_family_id,
    v_child_id,
    'Libros de texto y material escolar',
    850.00,
    v_user_id,
    'pending',
    NOW(),
    NOW()
  );

  -- 2.7 Suscripción Activa de Prueba (Plan Plus IA)
  INSERT INTO subscriptions (
    family_id,
    payer_user_id,
    plan_id,
    status,
    store,
    current_period_ends_at,
    entitlements,
    revenuecat_event_type,
    revenuecat_product_id,
    updated_at,
    ai_trial_usage,
    ai_monthly_usage
  ) VALUES (
    v_family_id,
    v_user_id,
    'plus_ia_monthly',
    'active',
    'play_store',
    NOW() + INTERVAL '1 year',
    ARRAY['essential_access', 'ai_access'],
    'INITIAL_PURCHASE',
    'coparenting_plus_monthly',
    NOW(),
    0,
    0
  );

  -- 2.8 Ficha Médica de Emergencia (Alergias, Vacunas y Consulta)
  INSERT INTO medical_allergies (
    family_id,
    child_id,
    name,
    notes,
    severity,
    created_by_user_id,
    created_at
  ) VALUES (
    v_family_id,
    v_child_id,
    'Penicilina',
    'Reacción alérgica con urticaria leve; usar alternativas recetadas',
    'moderada',
    v_user_id,
    NOW()
  );

  INSERT INTO medical_vaccines (
    family_id,
    child_id,
    vaccine_name,
    applied_date,
    next_dose_date,
    notes,
    created_by_user_id,
    created_at
  ) VALUES (
    v_family_id,
    v_child_id,
    'Triple Viral (SRP)',
    '2024-05-15',
    '2027-05-15',
    'Esquema completo al corriente',
    v_user_id,
    NOW()
  );

  INSERT INTO medical_records (
    family_id,
    child_id,
    record_type,
    title,
    description,
    doctor_name,
    record_date,
    created_by_user_id,
    created_at
  ) VALUES (
    v_family_id,
    v_child_id,
    'cita',
    'Control Anual Pediátrico',
    'Desarrollo y crecimiento general en percentil óptimo. Sin observaciones.',
    'Dra. Elena Gómez - Pediatra',
    CURRENT_DATE,
    v_user_id,
    NOW()
  );

  -- 2.9 Registro de Auditoría
  INSERT INTO audit_entries (
    family_id,
    actor_user_id,
    action,
    resource_type,
    resource_id,
    metadata,
    created_at
  ) VALUES (
    v_family_id,
    v_user_id,
    'family.created',
    'families',
    v_family_id::text,
    '{}'::jsonb,
    NOW()
  );

END $$;

COMMIT;
