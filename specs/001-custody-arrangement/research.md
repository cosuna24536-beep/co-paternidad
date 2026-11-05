# Research: Custody Arrangement Configuration

**Feature**: `001-custody-arrangement`
**Date**: 2026-11-04

## Decision 1: Turno Calculation Strategy

**Decision**: Pure in-memory date arithmetic — no stored "turno" values per day.

**Rationale**: Custody régimens are deterministic given a start date and type. Storing pre-computed turno records would require a background job and could become stale. Calculating on-the-fly for a single date takes microseconds and needs no extra DB query.

**Alternatives considered**:
- Storing a `custody_days` table with one row per day → rejected: unbounded growth, maintenance burden, stale data risk.
- Calculating in a PostgreSQL function → rejected: harder to unit test, moves business logic into DB layer, contradicts project convention of service-layer logic.

## Decision 2: Arrangement Scope (per family, not per child)

**Decision**: One active arrangement per family. All children share the same régimen.

**Rationale**: The spec explicitly states this assumption. Mexican custody law typically establishes a single régimen for all minor children of the same couple. Per-child arrangements would add significant complexity without a user story requiring it.

**Alternatives considered**:
- Per-child arrangements → rejected: out of spec scope, no user story, can be a future enhancement.

## Decision 3: 5-2-2-5 Rotation Reference Point

**Decision**: The arrangement stores a `reference_date` (a Monday). Day 1 of the cycle is that Monday. The pattern is: Parent A days 1–5, Parent B days 6–7, Parent A days 8–9, Parent B days 10–14, repeat (14-day cycle).

**Rationale**: The 5-2-2-5 pattern has a fixed 14-day cycle. Anchoring to a known Monday makes "which day of the cycle is today?" a simple `(today - reference_date) % 14` calculation.

**Alternatives considered**:
- Storing which parent "has" day 1 → equivalent, slightly less obvious.
- Using ISO week numbers → fragile across year boundaries.

## Decision 4: Semanas Alternas Reference Point

**Decision**: The arrangement stores a `reference_date` (any Monday) and `parent_a_user_id` (who has the even cycle weeks). Cycle week = `floor((today - reference_date) / 7) % 2`. Week 0 → Parent A, Week 1 → Parent B.

**Rationale**: ISO week numbers change each year; a simple offset from a known reference Monday is stable forever.

## Decision 5: Días Fijos Storage Format

**Decision**: Two integer arrays stored in the arrangement JSONB config: `parent_a_days: [1,2,3]` and `parent_b_days: [4,5]` where 1=Monday … 7=Sunday. Days not in either array → "sin turno" (no turno shown for that day).

**Rationale**: JSONB in PostgreSQL allows flexible config per régimen type without needing type-specific columns. The array fits the existing PostgreSQL `pg` driver without special handling.

## Decision 6: Change Request Supersession

**Decision**: When a new change request is submitted and a previous one is `pending`, the previous one is automatically set to `cancelled` in the same DB transaction.

**Rationale**: Only one pending request per family prevents UX confusion about which request the co-parent is being asked to approve. This matches FR-012 exactly.

## Decision 7: Expense Split Integration

**Decision**: The custody arrangement's `expense_split_pct_a` (integer 1–99) is returned in the existing `/families/:id` or a new `/families/:id/custody` endpoint. The Flutter `FamilyService` will expose it for pre-filling the expense form.

**Rationale**: The expense screen already has a split field. Adding a default from the custody arrangement requires only reading the custody arrangement at expense-creation time — no schema change to the `expenses` table.

## Decision 8: Notification Mechanism

**Decision**: Re-use the existing FCM infrastructure (migration 013 added `fcm_token` to `users`). A helper function sends a push notification to the other co-parent when a proposal is submitted or a change request is made. Notification is best-effort (failure does not roll back the arrangement write).

**Rationale**: The FCM infrastructure is already in place. Adding a full notification queue system is out of scope for this feature.

## Resolved Clarifications

All items from the spec were covered by assumptions or the decisions above. No NEEDS CLARIFICATION markers remain.
