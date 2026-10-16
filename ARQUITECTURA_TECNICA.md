# 🏗️ CoParenting MX - Documento de Arquitectura Técnica

> **Versión del Sistema:** `1.0.6+27`  
> **Package ID:** `com.coparentingmx.app`  
> **Fecha de Actualización:** Octubre 2026

---

## 📐 1. Visión General del Sistema

CoParenting MX está construida bajo una arquitectura cliente-servidor desacoplada y contenerizada, diseñada para alta disponibilidad, integridad legal de datos y experiencia móvil nativa fluida.

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│                           CAPA DE CLIENTE MÓVIL                             │
│                                                                             │
│  Flutter 3.x (Dart)  •  Material Design 3  •  Android & iOS                 │
│  ├── Gestor de Estado: ChangeNotifier / Services                            │
│  ├── Almacenamiento Seguro: SharedPreferences / Flutter Secure Storage      │
│  ├── Pagos y Suscripciones: RevenueCat SDK (purchases_flutter)              │
│  ├── Autenticación: Google Sign-In SDK + JWT                                │
│  └── Motor de Reportes: PDF Rendering con hash criptográfico SHA-256        │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │ HTTPS / TLS (JSON REST)
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           CAPA DE APLICACIÓN (API)                          │
│                                                                             │
│  Node.js 20 LTS + TypeScript + Express (Contenedor Docker "coparenting-api")│
│  ├── Middlewares: CORS, Rate Limiting, JWT Auth, Logging                    │
│  ├── Endpoints:                                                             │
│  │   ├── /auth (Registro, Login, Google OAuth, Perfil)                     │
│  │   ├── /families (Onboarding, Miembros, Hijos, Códigos de Invitación)    │
│  │   ├── /families/:id/events (Calendario de Custodia y Eventos)            │
│  │   ├── /families/:id/expenses (Gastos 50/50, Balances y Liquidaciones)    │
│  │   ├── /families/:id/diary (Fotos, Hitos, Reacciones)                     │
│  │   ├── /families/:id/medical (Alergias, Vacunas, Pediatra, Contactos)     │
│  │   ├── /families/:id/ai (Mediación con Gemini, Límite de 10 en Trial)     │
│  │   └── /webhooks/revenuecat (Sincronización de eventos de suscripción)    │
│  └── Integración IA: Google Generative AI (Gemini Flash / Pro)              │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │ Conexión TCP / Pool de Clientes
                                       ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                         CAPA DE PERSISTENCIA (DATABASE)                     │
│                                                                             │
│  PostgreSQL 16 (Contenedor Docker "coparenting-postgres")                   │
│  ├── Migraciones Versionadas: 001_initial_schema.sql a 011_ai_trial_usage.sql│
│  ├── Índices B-Tree optimizados en family_id, created_at, status            │
│  └── Volúmenes persistentes gestionados en el host Ubuntu                   │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 🗄️ 2. Modelo de Datos Relacional (PostgreSQL)

La base de datos relacional garantiza la integridad referencial y la inmutabilidad de los registros familiares:

```mermaid
erDiagram
    USERS ||--o{ FAMILY_MEMBERS : pertenece
    FAMILIES ||--o{ FAMILY_MEMBERS : agrupa
    FAMILIES ||--o{ CHILDREN : tiene
    FAMILIES ||--o{ EVENTS : agenda
    FAMILIES ||--o{ EXPENSES : registra
    FAMILIES ||--o{ DIARY_ENTRIES : publica
    FAMILIES ||--o{ SUBSCRIPTIONS : contrata
    CHILDREN ||--o{ MEDICAL_RECORDS : contiene
    EXPENSES ||--o{ EXPENSE_SETTLEMENTS : liquida

    USERS {
        uuid id PK
        string email UK
        string password_hash
        string display_name
        string role
        string google_id
        timestamp created_at
    }

    FAMILIES {
        uuid id PK
        string name
        string invite_code UK
        timestamp created_at
    }

    SUBSCRIPTIONS {
        uuid id PK
        uuid family_id FK
        string plan_id
        string status
        integer ai_trial_usage
        timestamp trial_ends_at
        timestamp expires_at
    }

    EXPENSES {
        uuid id PK
        uuid family_id FK
        uuid created_by FK
        numeric amount
        string category
        string description
        string evidence_url
        string status
        timestamp created_at
    }
```

### Migraciones Implementadas
1. `001_initial_schema.sql`: Creación de usuarios, familias y membresías.
2. `002_children_and_events.sql`: Gestión de hijos y eventos del calendario.
3. `003_expenses_and_balances.sql`: Tabla de gastos y balances compartidos.
4. `004_medical_records.sql`: Historial clínico pediátrico, alergias y vacunas.
5. `005_diary_entries.sql`: Bitácora fotográfica de crecimiento y notas.
6. `006_subscriptions.sql`: Entitlements y estados de suscripción.
7. `007_add_expense_evidence.sql`: Soporte para URLs de tickets y facturas.
8. `008_diary_media.sql`: Almacenamiento de fotos y multimedia en diario.
9. `009_notifications.sql`: Centro de notificaciones en tiempo real.
10. `010_expense_settlement.sql`: Tabla y flujo formal de liquidación contable 50/50.
11. `011_add_ai_trial_usage.sql`: Contador atómico de consultas IA durante el período de prueba (`ai_trial_usage integer not null default 0`).

---

## 💳 3. Pasarela de Pagos y Suscripciones (RevenueCat + Google Play)

### Entitlements y Paquetes
- **`essential_access`**: Acceso base otorgado tanto al plan Esencial como al plan Plus IA.
- **`ai_access`**: Acceso exclusivo al asistente inteligente, otorgado únicamente a suscriptores de `plus_ia_monthly` o `plus_ia_yearly`.

### Lógica de Control de Prueba Gratuita (Trial)
- Al crear una familia, el backend asigna automáticamente un `trial_ends_at` a 15 días (`now() + interval '15 days'`).
- Durante este período, `requireUsableAiAccess()` en el backend valida:
  ```typescript
  const MAX_AI_TRIAL_CALLS = 10;
  if (!hasAiAccess && isWithinTrial) {
    if (subscription.ai_trial_usage >= MAX_AI_TRIAL_CALLS) {
      return res.status(402).json({
        error: "ai_trial_limit_reached",
        message: "Has alcanzado el límite de 10 consultas gratuitas de IA durante tu prueba.",
      });
    }
  }
  ```
- Si el usuario cuenta con `ai_access` mediante suscripción de pago activa, las consultas son **ilimitadas**.

---

## 🤖 4. Integración de Inteligencia Artificial (Google Gemini)

- **SDK:** `@google/genai` conectado a Gemini 1.5 Flash.
- **System Instructions:** Diseñado con salvaguardas éticas y psicológicas especializadas en bienestar infantil y mediación familiar.
- **Filtro de Hostilidad:** Detecta palabras peyorativas o acusaciones en borradores de mensajes entre progenitores y sugiere reformulaciones amigables y asertivas.
- **Garantía Legal:** El asistente no emite sentencias jurídicas, sino acuerdos de convivencia pacífica sugeridos.

---

## ⚖️ 5. Certificación Legal de Reportes en PDF

El servicio [`PdfReportService`](file:///d:/03_Proyectos/co-paternidad/apps/mobile-flutter/lib/services/pdf_report_service.dart) implementa un protocolo de certeza jurídica:
1. **Recopilación Exhaustiva:** Consolida todos los registros financieros, asistencias y atenciones médicas con sus respectivas fechas y autores.
2. **Cálculo de Huella Criptográfica:** Genera un hash SHA-256 del contenido canónico del documento.
3. **Sello de Tiempo y Firma:** Imprime en el encabezado y pie de página el código de autenticidad, fecha/hora exacta de emisión y advertencia legal de validez conforme al Código Nacional de Procedimientos Civiles y Familiares.

---

## 🚢 6. Infraestructura y Despliegue en Servidor

- **Host:** Servidor Ubuntu dedicado (`codex-servidor` en red interna `192.168.1.87`).
- **Orquestación:** Docker Compose (`deploy/selfhost/docker-compose.linux.yml`).
- **Servicios:**
  - `coparenting-postgres`: Base de datos PostgreSQL con datos persistidos en volumen host.
  - `coparenting-api`: Servidor Express compilado a imagen de producción Node Alpine.
- **Herramientas de Monitoreo MCP:**
  - Integrado servidor **`google-play-mcp`** mediante `uvx` y autenticado con cuenta de servicio de Google Cloud para inspección de tracks, versiones y métricas de Google Play Console.
