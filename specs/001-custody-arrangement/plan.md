# Implementation Plan: Custody Arrangement Configuration

**Branch**: `001-custody-arrangement` | **Date**: 2026-11-04 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-custody-arrangement/spec.md`

## Summary

Co-parents need a shared, mutually-confirmed custody régimen that drives the dashboard turno banner, provides a default expense split %, and blocks the calendar's turno-coloring feature. This implementation adds two new PostgreSQL tables (`custody_arrangements`, `custody_change_requests`), five new API endpoints inside the existing `server.ts` monolith, three new Flutter artifacts (a setup screen, a banner widget, and service methods), and one database migration (`014_add_custody_arrangement.sql`).

## Technical Context

**Language/Version**: Dart 3.12 (Flutter) + TypeScript 6 (Node.js/Fastify 5)

**Primary Dependencies**: Fastify 5 · Zod (validation) · `pg` (PostgreSQL) · Flutter 3.12 · `flutter_secure_storage` (tokens)

**Storage**: PostgreSQL — two new tables via migration `014`

**Testing**: Manual device testing on Samsung S22 (`R5CTA0VZZ8B`) and A55 (`RZCXB1WK7MR`); `flutter analyze` + `npm run typecheck` gates

**Target Platform**: Android (primary); iOS parity in same code path

**Project Type**: Mobile app (Flutter) + API service (Fastify)

**Performance Goals**: Dashboard banner renders without additional network call on the existing dashboard fetch; turno calculation is pure in-memory date math

**Constraints**: Parameterized SQL only (no string interpolation); JWT validated with `jsonwebtoken.verify()`; no PII in Crashlytics logs

**Scale/Scope**: Single arrangement per family; ~2 new API routes per CRUD pair; ~3 new Flutter files

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Seguridad No Negociable | ✅ PASS | All new SQL uses `$1`/`$2` params; auth middleware applied before every handler; no PII in logs |
| II. Control de Publicación | ✅ PASS | No build or Play Console action required |
| III. Consistencia de Stack | ✅ PASS | Fastify 5 · Flutter 3.12 · PostgreSQL · Zod — no new frameworks |
| IV. Convenciones de Código | ✅ PASS | New screen via `/flutter-screen` skill; async/await + try/catch in service; leer `lib/theme/` before UI |
| V. Calidad Antes de Velocidad | ✅ PASS | `typecheck` + `flutter analyze` must pass before deploy |
| VI. Simplicidad e Intención | ✅ PASS | No abstractions beyond what spec requires; no future-proofing layers |

**Post-Phase 1 Re-check**: ✅ All pass — no violations introduced in design artifacts.

## Project Structure

### Documentation (this feature)

```text
specs/001-custody-arrangement/
├── plan.md              # This file
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/
│   └── custody-api.md   # Phase 1 output
└── tasks.md             # Phase 2 output (/speckit-tasks)
```

### Source Code (repository root)

```text
apps/api/src/
├── migrations/
│   └── 014_add_custody_arrangement.sql   # NEW — two tables + indexes
└── server.ts                              # NEW endpoints added inline (project convention)

apps/mobile-flutter/lib/
├── screens/
│   └── custody_setup_screen.dart         # NEW — wizard for propose/confirm/change
├── widgets/
│   └── custody_banner.dart               # NEW — dashboard turno banner
└── services/
    └── family_service.dart               # MODIFIED — add custody methods
```

**Structure Decision**: Mobile + API (Option 3). Routes are inline in `server.ts` per project convention — no separate route files are used anywhere in this codebase.

## Complexity Tracking

No constitution violations. No complexity justification needed.
