# CoParenting MX — Organización familiar entre dos hogares

> **CoParenting MX** ayuda a madres, padres y tutores a organizar calendarios, finanzas, acuerdos y registros familiares entre dos hogares desde una sola aplicación. Es una herramienta de organización y coordinación; no garantiza validez judicial automática ni sustituye asesoría legal, médica o terapéutica.

[![Flutter](https://img.shields.io/badge/Dart_%2F_Flutter-%5E3.12.0-02569B?logo=flutter)](https://flutter.dev)
[![Fastify](https://img.shields.io/badge/Fastify-5.x-000000?logo=fastify)](https://fastify.dev)
[![TypeScript](https://img.shields.io/badge/TypeScript-6.x-3178C6?logo=typescript)](https://www.typescriptlang.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql)](https://www.postgresql.org/)
[![Google Play](https://img.shields.io/badge/Google_Play-v1.2.4_(58)-34A853?logo=googleplay)](https://play.google.com/console)
[![Tests](https://img.shields.io/badge/Flutter_Tests-20%2F20_passing-10B981)](apps/mobile-flutter/test)
[![RevenueCat](https://img.shields.io/badge/RevenueCat-v9-E75252)](https://www.revenuecat.com/)

---

## Módulos y Capacidades (`v1.2.4`)

- **Calendario de Custodia, Festivos e Intercambios:** Gestión de turnos regulares y alternancia de días festivos, protocolo de mochila e intercambio, verificación presencial de entregas (`CustodyCheckinCard`), solicitudes de cambio (`CustodySwapCard`) con expiración automática 24 horas antes de la fecha original, y exportación directa al calendario del teléfono en formato `.ics` RFC 5545 (`CalendarExportBottomSheet`).
- **Finanzas y Gastos Compartidos:** Registro de gastos con división configurable (50/50 o personalizada), barra bipolar de balance en tiempo real, adjunto de comprobantes y flujo de liquidación de saldos con referencia SPEI.
- **Expediente Médico Pediátrico y Curvas OMS:** Registro de alergias por severidad, esquema de vacunación, recetas y consultas, junto con seguimiento antropométrico (estatura, peso, perímetro cefálico, IMC estimado y referencia de percentiles OMS P15–P85) y tarjeta de emergencia compartible.
- **Tareas Compartidas:** Listas familiares colaborativas (`TasksScreen`) con subtareas/checklist, prioridad, filtros por estado y asignación por hijo o progenitor.
- **Mediador de Comunicación BIFF con IA:** Asistente enfocado en el método *BIFF* (Breve, Informativo, Firme y Amigable) integrado tanto en el chat de asistente (`AiChatScreen`) como en la mensajería entre progenitores (`P2pChatScreen`) y en propuestas de intercambio (`/families/:familyId/ai/biff-swap`), respaldado por Groq / Gemini con fallback local determinista.
- **Diario, Escuela, Documentos y Bóveda:** Bitácora con media y reacciones, seguimiento escolar, repositorio de documentos y acuerdos familiares.
- **Invitación Bilateral y Deep Links:** Vinculación del segundo progenitor mediante código manual de 8 caracteres o enlace directo (`https://coparentingmx.caalisolutions.com/join`) con verificación App Links (`.well-known/assetlinks.json` en Cloudflare Pages) y manejo seguro de arranque en frío.
- **Modo Offline Resiliente:** Caché local con marcas de tiempo (`OfflineCacheService`) y cola FIFO de mutaciones (`cpmx_offline_mutations_queue`) para operar sin conexión y sincronizar automáticamente al recuperar red.
- **Seguridad, 2FA y Trazabilidad:** Almacenamiento cifrado de tokens JWT (`flutter_secure_storage`), autenticación biométrica (`local_auth`) y PIN de 4 dígitos, autorización 2FA entre dispositivos con verificación numérica en tiempo real, Firebase App Check y generación de reportes PDF con firma de integridad SHA-256 (`PdfReportService`).

---

## Sistema de Diseño (`AppTheme` — Neutralidad Nórdica & Calma)

La aplicación sigue una arquitectura visual estricta en [app_theme.dart](apps/mobile-flutter/lib/theme/app_theme.dart) diseñada para maximizar la calma cognitiva y la ergonomía táctil (zonas interactivas `>= 44dp`):

- **Arquitectura cromática de 3 capas:**
  - *Modo Oscuro (Nordic Slate):* Fondo base carbón mate (`#121316`), superficies de tarjetas (`#1C1E22` / `#242830`), bordes (`#2B303A`) y acentos semánticos controlados (zafiro `#3B82F6`, esmeralda `#10B981`, ámbar `#F59E0B`).
  - *Modo Claro (Nordic Pure Paper):* Fondo (`#F8F9FA`), tarjetas blancas (`#FFFFFF`), bordes (`#E5E7EB`) y acentos primarios (`#1D4ED8`, `#059669`, `#D97706`).
- **Tokens centralizados con cero desviaciones:**
  - `AppSpacing`: escala única `4, 8, 12, 16, 24, 32` (y helpers `v4..v32`, `h4..h32`).
  - `AppRadius`: escala de 4 radios `12` (chips/badges), `16` (botones/inputs), `24` (tarjetas/tiles/dock) y `32` (sheets/modales).
  - `AppTypography`: `Inter` para texto general y `JetBrains Mono` con figuras tabulares (`tabularFigures`) para saldos, métricas OMS, fechas y códigos 2FA en la escala `12, 14, 16, 22, 28, 44`.
- **Interacción y Navegación Adaptable:** Botones táctiles con micro-relieve y respuesta háptica (`Tactile3DButton`), transiciones Material Motion (`animations`) y navegación adaptable en [main_screen.dart](apps/mobile-flutter/lib/screens/main_screen.dart) (`Floating Dock` de 4 pestañas en móvil y `NavigationRail` en pantallas con ancho `>= 720px`). El header del Dashboard separa el ícono de perfil (`ProfileScreen`: foto, tema, seguridad y cuenta — solo personal) de un menú de 3 puntos (`PopupMenuButton`) con los ajustes de familia (`SettingsScreen`: invitación, hijos, split 50/50, reportes, check-in).

---

## Arquitectura y Stack Tecnológico

```text
┌───────────────────────────────────────────────────────────────────────────┐
│                         CoParenting MX (Ecosistema)                       │
└───────────────────────────────────────────────────────────────────────────┘
                 │                                       │
                 ▼                                       ▼
┌─────────────────────────────────┐     ┌───────────────────────────────────┐
│      App Móvil (Flutter)        │     │      Backend API (Node.js)        │
│    Dart ^3.12.0 · Android/iOS   │     │   Fastify 5 · TypeScript 6        │
│                                 │     │                                   │
│ • AppTheme (Tokens 12..32/Mono) │HTTPS│ • Validación Zod + JWT + bcryptjs │
│ • OfflineCacheService (FIFO)    │────►│ • PostgreSQL 16 (migraciones 021) │
│ • RevenueCat SDK v9 / Google    │     │ • Groq / Gemini AI (Método BIFF)  │
│ • Firebase FCM / Crashlytics    │     │ • Rate limit, Helmet & Multipart  │
└─────────────────────────────────┘     └───────────────────────────────────┘
                 │                                       │
                 ▼                                       ▼
┌─────────────────────────────────┐     ┌───────────────────────────────────┐
│   Cloudflare Pages (Web/Links)  │     │   Infraestructura Docker Host     │
│ • App Links (assetlinks.json)   │     │ • Docker Compose + Caddy TLS      │
│ • Flujo /join y legales         │     │ • Backups automáticos a GCS       │
└─────────────────────────────────┘     └───────────────────────────────────┘
```

| Capa | Tecnología |
| --- | --- |
| App móvil | Flutter · Dart SDK `^3.12.0` · Material 3 (`animations`, `google_fonts`) |
| Backend API | Node.js · Fastify 5 (`^5.6.2`) · TypeScript 6 (`~6.0.3`) · Zod 4 (`^4.1.13`) |
| Base de datos | PostgreSQL 16 (`pg`), 21 migraciones SQL versionadas (`001`–`021`) |
| Auth y Seguridad | JWT (`jsonwebtoken`), Google Sign-In (`^7.2.0`), `flutter_secure_storage`, `local_auth`, 2FA por dispositivo |
| Push y Observabilidad | Firebase (`firebase_core`, `firebase_messaging`, `firebase_crashlytics`, `firebase_app_check`, `firebase_analytics`) |
| Monetización | RevenueCat (`purchases_flutter: ^9.9.1`) y Google Play Billing |
| Reportes y Exportación | `pdf`, `printing`, `crypto` (SHA-256) e importación `.ics` RFC 5545 |

---

## Planes Comerciales

La suscripción es por espacio familiar: quien contrata invita al otro progenitor sin necesidad de una segunda suscripción. Todos los planes funcionan sin anuncios.

| Plan | Precio | Prueba | Incluye |
| :--- | ---: | :--- | :--- |
| Gratis | $0 MXN | Permanente | Crear/vincular familia, calendario y chat familiar básico (sin IA, sin anuncios) |
| Familiar Esencial | $69 MXN/mes | 14 días | Organización completa, gastos, diario, expediente médico, reportes y 10 consultas IA/mes por familia |
| Familiar Plus IA (Mensual) | $139 MXN/mes | 10 días | Todo Esencial y cupo ampliado de consultas IA por familia/mes |
| Familiar Plus IA (Anual) | $999 MXN/año | 10 días | Todo Plus; ahorro aproximado del 40.1% frente al pago mensual |

Durante el periodo de prueba de Plus el límite de consultas de IA es de 10 por familia. Para el alcance completo y condiciones de tienda consulta [`docs/plan-comercial.md`](docs/plan-comercial.md).

---

## Estructura del Repositorio

```text
co-paternidad/
├── apps/
│   ├── api/                        # Backend Fastify 5 + PostgreSQL (TypeScript)
│   │   ├── src/migrations/         # Migraciones SQL versionadas (001 a 021)
│   │   ├── src/server.ts           # Endpoints REST, auth 2FA, IA BIFF y webhooks
│   │   └── Dockerfile              # Imagen de producción
│   └── mobile-flutter/             # Aplicación móvil Flutter (Android / iOS)
│       ├── lib/
│       │   ├── models/             # Modelos de dominio y suscripción
│       │   ├── screens/            # 25 pantallas (Dashboard, Calendario, Gastos, Salud, Tareas, IA, etc.)
│       │   ├── services/           # ApiClient, Auth, Family, OfflineCache, PDF, DeepLink, Play/Purchases
│       │   ├── theme/              # Tokens centralizados (AppSpacing, AppRadius, AppTypography, AppTheme)
│       │   └── widgets/            # 16 componentes reutilizables (CustodyBanner, CustodySwapCard, Tactile3DButton)
│       ├── test/                   # 7 suites de pruebas unitarias y de widgets (20 tests)
│       └── pubspec.yaml            # Dependencias y versión actual (1.2.4+58)
├── collab/                         # Protocolo y bitácora compartida entre agentes (PROTOCOL, STATE, LOG)
├── deploy/selfhost/                # Manifiestos Docker Compose y proxy para servidor de producción
├── docs/                           # Documentación técnica, plan comercial, compliance y capturas de tienda
├── marketing/                      # Landing page (/join, .well-known/assetlinks.json) y reels en Remotion
├── public/                         # Documentos legales públicos (privacidad, términos, eliminación de cuenta/datos)
├── scripts/                        # Utilidades de salud API, backups GCS y automatización de Play Console
├── CLAUDE.md                       # Convenciones de ingeniería, dispositivos ADB y reglas de release
├── AGENTS.md                       # Reglas de coordinación multiagente
└── package.json                    # Scripts de orquestación del monorepo
```

---

## Desarrollo, Pruebas y Compilación

### Prerrequisitos
- Flutter (`Dart SDK ^3.12.0`) y Android SDK configurado
- Node.js 20+ LTS y npm
- PostgreSQL 16 (local o vía Docker Compose)

### 1. Backend API (`apps/api`)
```bash
# Instalar dependencias
npm run api:install

# Ejecutar migraciones SQL (001 a 021)
npm run api:migrate

# Iniciar servidor en modo watch
npm run api:dev

# Verificación de tipos y pruebas del backend
npm run api:typecheck
npm --prefix apps/api test
```

### 2. App Móvil (`apps/mobile-flutter`)
```bash
# Ejecutar en dispositivo Android conectado
npm run flutter:android

# Análisis estático y suite completa de pruebas (debe resultar 0 issues y 20/20 passing)
cd apps/mobile-flutter
flutter analyze
flutter test
```

### 3. Build de Producción para Google Play
```bash
cd apps/mobile-flutter
flutter build appbundle --release
```
El artefacto firmado se genera en `apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab` e incluye automáticamente la tabla de desofuscación R8 en `BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map`.

> **Nota operativa:** La compilación de `.aab` de release y la ejecución de scripts de subida a Google Play Console (`scripts/upload_to_play_console.py`, `scripts/promote_to_production.py`) requieren autorización explícita previa.

---

## Licencia

Desarrollado para **CoParenting MX** por **C&A Solutions**. Todos los derechos reservados.
