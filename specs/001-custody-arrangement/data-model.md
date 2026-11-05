# Data Model: Custody Arrangement Configuration

**Feature**: `001-custody-arrangement`
**Date**: 2026-11-04
**Migration**: `014_add_custody_arrangement.sql`

## Entity: custody_arrangements

Represents the agreed (or proposed) custody régimen for a family.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `id` | `UUID` | PK, default `gen_random_uuid()` | |
| `family_id` | `UUID` | NOT NULL, FK → `families.id` ON DELETE CASCADE | |
| `arrangement_type` | `TEXT` | NOT NULL, CHECK IN enum | `alternating_weeks`, `fixed_days`, `5_2_2_5`, `custom`, `flexible` |
| `config` | `JSONB` | NOT NULL, default `'{}'` | Type-specific params (see Config Shapes) |
| `expense_split_pct_a` | `SMALLINT` | NOT NULL, default 50, CHECK 1–99 | % assigned to proposer (parent A) |
| `legal_basis` | `TEXT` | NULLABLE, CHECK IN enum | `judicial`, `voluntary`, `informal` |
| `status` | `TEXT` | NOT NULL, default `'pending'`, CHECK IN enum | `pending`, `active`, `archived` |
| `proposed_by_user_id` | `UUID` | NOT NULL, FK → `users.id` | |
| `confirmed_by_user_id` | `UUID` | NULLABLE, FK → `users.id` | Set when status → active |
| `proposed_at` | `TIMESTAMPTZ` | NOT NULL, default `now()` | |
| `confirmed_at` | `TIMESTAMPTZ` | NULLABLE | |
| `archived_at` | `TIMESTAMPTZ` | NULLABLE | |

**Indexes**:
- `idx_custody_arrangements_family_status` ON `(family_id, status)` — primary lookup pattern

**Constraints**:
- At most one `active` arrangement per family (enforced at application level + partial unique index on `(family_id) WHERE status = 'active'`)

### Config Shapes (JSONB)

**alternating_weeks**:
```json
{
  "reference_date": "2026-11-03",
  "parent_a_user_id": "<uuid>"
}
```

**fixed_days**:
```json
{
  "parent_a_days": [1, 2, 3],
  "parent_b_days": [4, 5]
}
```
Day integers: 1=Monday … 7=Sunday.

**5_2_2_5**:
```json
{
  "reference_date": "2026-11-03",
  "parent_a_user_id": "<uuid>"
}
```
Cycle: 14 days from reference_date. Days 1–5 = Parent A, 6–7 = Parent B, 8–9 = Parent A, 10–14 = Parent B.

**custom**:
```json
{
  "description": "Free text describing the schedule"
}
```
No turno calculation.

**flexible** (Sin Régimen Fijo):
```json
{}
```
No parameters needed.

---

## Entity: custody_change_requests

Represents a pending proposal to modify the active custody arrangement.

| Column | Type | Constraints | Notes |
|--------|------|-------------|-------|
| `id` | `UUID` | PK, default `gen_random_uuid()` | |
| `family_id` | `UUID` | NOT NULL, FK → `families.id` ON DELETE CASCADE | |
| `requested_by_user_id` | `UUID` | NOT NULL, FK → `users.id` | |
| `new_arrangement_type` | `TEXT` | NOT NULL, CHECK IN same enum | |
| `new_config` | `JSONB` | NOT NULL, default `'{}'` | Same shapes as custody_arrangements.config |
| `new_expense_split_pct_a` | `SMALLINT` | NULLABLE, CHECK 1–99 | null = keep existing split |
| `new_legal_basis` | `TEXT` | NULLABLE | null = keep existing |
| `status` | `TEXT` | NOT NULL, default `'pending'`, CHECK IN enum | `pending`, `approved`, `rejected`, `cancelled` |
| `responded_by_user_id` | `UUID` | NULLABLE, FK → `users.id` | |
| `created_at` | `TIMESTAMPTZ` | NOT NULL, default `now()` | |
| `responded_at` | `TIMESTAMPTZ` | NULLABLE | |

**Indexes**:
- `idx_custody_change_requests_family_status` ON `(family_id, status)`

---

## State Transitions

### custody_arrangements

```
                    propose
(none) ──────────────────────► pending
                                  │
                    confirm        │  cancel (by proposer)
                 ┌─────────────────┤
                 ▼                 ▼
               active           archived
                 │
  change request approved
                 │
       (new arrangement active, old → archived)
```

### custody_change_requests

```
                   submit
(none) ──────────────────► pending
                               │
            approve ───────────┤──────── reject
               │               │            │
               ▼               │            ▼
           approved        cancelled     rejected
                           (auto, on
                          new request)
```

---

## Validation Rules

- `arrangement_type` must be one of: `alternating_weeks`, `fixed_days`, `5_2_2_5`, `custom`, `flexible`
- `expense_split_pct_a` must be 1–99 (100 is disallowed — 100% to one parent is not a shared expense)
- `legal_basis` must be one of: `judicial`, `voluntary`, `informal` or null
- For `fixed_days` config: `parent_a_days` and `parent_b_days` must each be arrays of integers 1–7 with no overlap
- For `alternating_weeks` and `5_2_2_5` config: `reference_date` must be a valid ISO date string; `parent_a_user_id` must be a UUID of a co-parent in the family
- Only users with role `coParent` in `family_members` may propose, confirm, or respond to arrangements/requests
