# Tasks: Custody Arrangement Configuration

**Input**: Design documents from `specs/001-custody-arrangement/`

**Prerequisites**: plan.md ✅ · spec.md ✅ · research.md ✅ · data-model.md ✅ · contracts/ ✅

**Organization**: Tasks grouped by user story — each story is independently implementable and testable.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: User story the task belongs to (US1–US4)
- Paths: `apps/api/src/` for backend · `apps/mobile-flutter/lib/` for Flutter

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: One-time project structure changes needed before any implementation.

- [x] T001 Create migration file `apps/api/src/migrations/014_add_custody_arrangement.sql` (empty, to be filled in Phase 2)
- [x] T002 [P] Create Flutter screen stub `apps/mobile-flutter/lib/screens/custody_setup_screen.dart` via `/flutter-screen` skill (empty StatefulWidget, registered in routes)
- [x] T003 [P] Create Flutter widget stub `apps/mobile-flutter/lib/widgets/custody_banner.dart` (empty StatelessWidget returning SizedBox.shrink())

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Database schema and API auth/validation infrastructure that ALL user stories depend on.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [x] T004 Write SQL in `apps/api/src/migrations/014_add_custody_arrangement.sql`: table `custody_arrangements` with columns `id UUID PK`, `family_id UUID NOT NULL FK families.id ON DELETE CASCADE`, `arrangement_type TEXT NOT NULL CHECK IN ('alternating_weeks','fixed_days','5_2_2_5','custom','flexible')`, `config JSONB NOT NULL DEFAULT '{}'`, `expense_split_pct_a SMALLINT NOT NULL DEFAULT 50 CHECK (expense_split_pct_a BETWEEN 1 AND 99)`, `legal_basis TEXT CHECK IN ('judicial','voluntary','informal')`, `status TEXT NOT NULL DEFAULT 'pending' CHECK IN ('pending','active','archived')`, `proposed_by_user_id UUID NOT NULL FK users.id`, `confirmed_by_user_id UUID FK users.id`, `proposed_at TIMESTAMPTZ NOT NULL DEFAULT now()`, `confirmed_at TIMESTAMPTZ`, `archived_at TIMESTAMPTZ`; add partial unique index `ON (family_id) WHERE status = 'active'`; add index `idx_custody_arrangements_family_status ON (family_id, status)`
- [x] T005 Write SQL in `apps/api/src/migrations/014_add_custody_arrangement.sql`: table `custody_change_requests` with columns `id UUID PK`, `family_id UUID NOT NULL FK families.id ON DELETE CASCADE`, `requested_by_user_id UUID NOT NULL FK users.id`, `new_arrangement_type TEXT NOT NULL CHECK IN same enum as T004`, `new_config JSONB NOT NULL DEFAULT '{}'`, `new_expense_split_pct_a SMALLINT CHECK (1–99) NULLABLE`, `new_legal_basis TEXT NULLABLE`, `status TEXT NOT NULL DEFAULT 'pending' CHECK IN ('pending','approved','rejected','cancelled')`, `responded_by_user_id UUID FK users.id NULLABLE`, `created_at TIMESTAMPTZ NOT NULL DEFAULT now()`, `responded_at TIMESTAMPTZ NULLABLE`; add index `idx_custody_change_requests_family_status ON (family_id, status)`
- [x] T006 Add Zod schemas in `apps/api/src/server.ts` (near top of file with other schemas): `custodyArrangementTypeEnum`, `legalBasisEnum`, `custodyConfigSchema` (discriminated union by type), `proposeCustodySchema`, `changeRequestSchema`, `changeRequestActionSchema`; validate that `fixed_days` config has non-overlapping day arrays (integers 1–7 only)
- [x] T007 Add helper function `getCustodyCoParents(familyId, userId, pool)` in `apps/api/src/server.ts`: queries `family_members` for users with role `coParent` in the family; returns `{ self, other }` or throws 403 if caller lacks `coParent` role
- [x] T008 Add pure TypeScript function `calcTurno(arrangement, date)` in `apps/api/src/server.ts`: handles all 5 arrangement types; returns `{ parentUserId: string } | null`; for `alternating_weeks`: `Math.floor((date - referenceDate) / 7) % 2 === 0` → parent_a; for `5_2_2_5`: `(date - referenceDate) % 14` mapped to cycle pattern; for `fixed_days`: return parent whose days array includes `date.getDay()` (Sunday=0 → 7); for `custom`/`flexible`: return null
- [x] T009 Add service method `fetchCustody(familyId: string)` to `apps/mobile-flutter/lib/services/family_service.dart`: GET `/families/:id/custody`, returns nullable `CustodyArrangementDto`; add `CustodyArrangementDto` model class in same file or new `apps/mobile-flutter/lib/models/custody_arrangement.dart`

**Checkpoint**: Migration written, Zod schemas defined, turno helper ready, Flutter service method stubbed — user story implementation can begin.

---

## Phase 3: User Story 1 — Configure Initial Custody Arrangement (Priority: P1) 🎯 MVP

**Goal**: One co-parent proposes a custody arrangement, the other confirms it, and it becomes active.

**Independent Test**: Two test accounts in same family → Parent A proposes Semanas Alternas → GET shows `pending` → Parent B confirms → GET shows `active`. See `quickstart.md` Scenario 1.

### Implementation

- [x] T010 [US1] Add `GET /families/:familyId/custody` route in `apps/api/src/server.ts`: auth middleware, call `getCustodyCoParents`, query active/pending arrangement, compute `today_turno` via `calcTurno`, return response per contract `contracts/custody-api.md`; return `{ arrangement: null, pending_change_request: null }` when none exists
- [x] T011 [US1] Add `POST /families/:familyId/custody` route in `apps/api/src/server.ts`: auth + `coParent` role check via `getCustodyCoParents`; validate body with `proposeCustodySchema`; return 409 if active/pending already exists; INSERT into `custody_arrangements` with status `'pending'`; send FCM push notification to other co-parent (best-effort, do not throw on failure); return 201 `{ id, status: 'pending' }`
- [x] T012 [US1] Add `POST /families/:familyId/custody/confirm` route in `apps/api/src/server.ts`: verify pending arrangement exists; verify caller is NOT the proposer (return 403 if same user); UPDATE `status = 'active'`, `confirmed_by_user_id`, `confirmed_at`; return 200 `{ id, status: 'active' }`
- [x] T013 [US1] Add `POST /families/:familyId/custody/cancel` route in `apps/api/src/server.ts`: verify pending arrangement exists; verify caller IS the proposer; UPDATE `status = 'archived'`, `archived_at = now()`; return 200 `{ cancelled: true }`
- [x] T014 [US1] Build `CustodySetupScreen` wizard in `apps/mobile-flutter/lib/screens/custody_setup_screen.dart`: Step 1 — arrangement type selector (5 options with icons/descriptions); Step 2 — type-specific config form (days picker for `fixed_days`, date picker for `alternating_weeks`/`5_2_2_5`, text field for `custom`, nothing for `flexible`); Step 3 — confirm summary + expense split % slider (default 50); on submit call `FamilyService.proposeCustody()`; show success state with "Esperando confirmación de tu co-padre/madre" message; use colors/typography from `lib/theme/`; never hardcode hex values
- [x] T015 [US1] Add `proposeCustody(...)` and `confirmCustody()` methods to `apps/mobile-flutter/lib/services/family_service.dart`: POST `/families/:id/custody` and POST `/families/:id/custody/confirm`; async/await with try/catch; throw typed exceptions on 403/409

**Checkpoint**: US1 fully functional — two co-parents can reach an `active` custody arrangement via the app.

---

## Phase 4: User Story 2 — View Current Custody Status on Dashboard (Priority: P2)

**Goal**: Active custody arrangement shows as a turno banner on the dashboard; co-parents without an arrangement see a setup prompt.

**Independent Test**: With active arrangement → dashboard shows banner with correct parent name. With no arrangement → banner area shows setup prompt card. See `quickstart.md` Scenario 1 step 5.

### Implementation

- [x] T016 [P] [US2] Build `CustodyBanner` widget in `apps/mobile-flutter/lib/widgets/custody_banner.dart`: two states — (a) active arrangement: show régimen type label + "Turno de [name]" or "Sin régimen fijo" for flexible/custom, with "Solicitar Cambio" button; (b) no arrangement: show "Configura tu régimen de custodia" prompt card with CTA button to open `CustodySetupScreen`; use colors from `lib/theme/`; widget accepts `CustodyArrangementDto?` as parameter
- [x] T017 [US2] Integrate `CustodyBanner` into `apps/mobile-flutter/lib/screens/dashboard_screen.dart`: add `CustodyArrangementDto? _custodyArrangement` to state; call `FamilyService.fetchCustody()` in `_loadDashboardData()`; insert `CustodyBanner(arrangement: _custodyArrangement)` as first card below the balance hero card; keep existing auto-refresh (15s) — `fetchCustody` is included in each refresh cycle

**Checkpoint**: US2 complete — opening the dashboard always shows either the turno banner or the setup prompt.

---

## Phase 5: User Story 3 — Request a Change to Existing Arrangement (Priority: P3)

**Goal**: Either co-parent can propose a change to the active arrangement; the other must approve/reject it.

**Independent Test**: Active arrangement → Parent B submits change request → GET shows `pending_change_request` → Parent A approves → arrangement type updated. See `quickstart.md` Scenario 2.

### Implementation

- [x] T018 [US3] Add `POST /families/:familyId/custody/change-request` route in `apps/api/src/server.ts`: verify active arrangement exists (404 if not); validate body with `changeRequestSchema`; in a single transaction: set any existing pending change request to `cancelled`, INSERT new change request with status `pending`; send FCM notification to other co-parent; return 201 `{ id, status: 'pending' }`
- [x] T019 [US3] Add `PATCH /families/:familyId/custody/change-request/:requestId` route in `apps/api/src/server.ts`: verify request exists and is `pending`; validate body with `changeRequestActionSchema` (`action: 'approve' | 'reject'`); verify caller is NOT the requestor; on `approve` (in transaction): INSERT new `custody_arrangements` row with new config + status `active`, UPDATE old arrangement to `archived`, UPDATE change request to `approved`; on `reject`: UPDATE change request to `rejected`; return per contract
- [x] T020 [P] [US3] Add `submitChangeRequest(...)` and `respondToChangeRequest(id, action)` methods to `apps/mobile-flutter/lib/services/family_service.dart`
- [x] T021 [US3] Build Change Request UI in `apps/mobile-flutter/lib/screens/custody_setup_screen.dart`: add a "change request mode" (passed via constructor param `isChangeRequest: bool`); when in change mode, show existing arrangement summary + same wizard flow with pre-filled values; "Solicitar Cambio" button in `CustodyBanner` navigates here with `isChangeRequest: true`; show pending change request status card when `pending_change_request != null` in GET response (with Aprobar/Rechazar buttons for the non-requestor)

**Checkpoint**: US3 complete — the full propose/approve/reject change flow works end-to-end.

---

## Phase 6: User Story 4 — Configure Expense Split Percentage (Priority: P4)

**Goal**: The custody arrangement's expense split % pre-fills the expense creation form.

**Independent Test**: Arrangement with 60/40 split → open new expense form → split amounts show 60% / 40% pre-filled.

### Implementation

- [x] T022 [P] [US4] Ensure `expense_split_pct_a` is included in the `GET /families/:familyId/custody` response (already in T010's data model — verify it is returned and not stripped)
- [x] T023 [US4] Update `apps/mobile-flutter/lib/screens/custody_setup_screen.dart` wizard Step 3: expense split slider already added in T014; ensure it sends `expense_split_pct_a` in the POST body (1–99, default 50); add numeric label showing "X% / Y%"
- [x] T024 [US4] Read custody split in expense form: COMPLETED — Feature 3 implemented: migration 015 adds `split_pct_a` to expenses, POST /expenses auto-reads custody split, dialog shows slider pre-filled with custody %, user can override per-expense (2026-11-04)

**Checkpoint**: US4 complete — expense forms default to the custody-configured split %.

---

## Phase 7: Polish & Cross-Cutting Concerns

- [x] T025 [P] Run `npm run typecheck` in `apps/api/` — fix any TypeScript errors introduced by new routes/helpers
- [x] T026 [P] Run `flutter analyze` in `apps/mobile-flutter/` — fix any analysis warnings in new files
- [x] T027 Invoke `security-reviewer` agent on the five new API routes and `calcTurno` function in `apps/api/src/server.ts` (SQL queries, JWT auth, input validation)
  - Fixed HIGH: `proposeCustodySchema`/`changeRequestSchema` now validate config via `.superRefine()` against `custodyConfigSchema`
  - Fixed MEDIUM: GET custody route now uses `getCustodyCoParents` (coParent-only) instead of `requireActiveMember`
  - Known LOW: FCM uses Legacy API (deprecated Jun 2024) — migrate to FCM HTTP v1 when upgrading Firebase
- [x] T028 [P] Update `apps/mobile-flutter/lib/services/family_service.dart` JSDoc comments for new methods (one-line max per project conventions)
- [x] T029 Run `/deploy-local` to install on S22 (`R5CTA0VZZ8B`) and A55 (`RZCXB1WK7MR`); validate `quickstart.md` Scenario 3 (device test) — S22 installed successfully (2026-11-04); A55 not connected

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: No dependencies — start immediately; T002 and T003 are parallelizable
- **Phase 2 (Foundational)**: Depends on Phase 1 — **BLOCKS all user stories**
- **Phase 3 (US1)**: Depends on Phase 2 — first user story, MVP
- **Phase 4 (US2)**: Depends on Phase 3 (needs `fetchCustody` and active arrangement to test banner)
- **Phase 5 (US3)**: Depends on Phase 3 (needs an active arrangement to change)
- **Phase 6 (US4)**: Depends on Phase 3 (split % is part of arrangement configuration)
- **Phase 7 (Polish)**: Depends on all desired user story phases

### User Story Dependencies

- **US1 (P1)**: Can start after Phase 2 — no story dependencies
- **US2 (P2)**: Technically independent but needs an active arrangement to fully test; best after US1
- **US3 (P3)**: Needs US1 complete (requires active arrangement)
- **US4 (P4)**: Needs US1 complete (split % is set during arrangement proposal)

### Within Each User Story

- Zod schemas (T006) → route handlers (T010–T013, T018–T019) → Flutter service methods → Flutter UI
- Database migration (T004–T005) must be applied before any API endpoint is called

---

## Parallel Execution Examples

```
# Phase 1 — run simultaneously:
T002: custody_setup_screen.dart stub
T003: custody_banner.dart stub

# Phase 2 — T004 then T005 (same file, sequential); T006–T009 parallelizable after T004+T005:
T006: Zod schemas
T007: getCustodyCoParents helper
T008: calcTurno helper
T009: Flutter fetchCustody service method

# Phase 3 (US1) — T010–T013 share server.ts (sequential), T014–T015 are Flutter (parallel with API work):
API routes (T010→T011→T012→T013) ─── in parallel with ──► Flutter UI (T014+T015)

# Phase 4+5 US2 and US3 — once Phase 3 complete, can proceed in parallel:
Phase 4 (T016→T017) ─── in parallel with ──► Phase 5 (T018→T019→T020→T021)
```

---

## Implementation Strategy

### MVP First (US1 Only — ~1 day)

1. Phase 1: Setup stubs (30 min)
2. Phase 2: Foundational — migration + Zod + helpers (2–3 h)
3. Phase 3: US1 — propose/confirm flow + minimal Flutter wizard (3–4 h)
4. **STOP & VALIDATE**: Run `quickstart.md` Scenario 1 on device
5. Demo: two co-parents reach an active arrangement

### Incremental Delivery

1. MVP (US1) → dashboard prompt visible, arrangement created
2. Add US2 → turno banner live on dashboard
3. Add US3 → change request flow
4. Add US4 → expense split defaults
5. Each increment is independently deployable

---

## Notes

- `server.ts` routes must be added in sequential order — API endpoints in the same file cannot be parallelized across tasks
- Flutter files (`custody_setup_screen.dart`, `custody_banner.dart`, `family_service.dart`) CAN be worked in parallel with server.ts
- Apply migration with `npm run migrate` in `apps/api/` before testing any API endpoint
- Never hardcode hex colors or UI strings in Flutter widgets — use `lib/theme/` and string constants
- `security-reviewer` agent (T027) is mandatory per constitution before any PR on auth/SQL changes
