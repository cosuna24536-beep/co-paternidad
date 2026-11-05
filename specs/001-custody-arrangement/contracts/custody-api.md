# API Contract: Custody Arrangement

**Feature**: `001-custody-arrangement`
**Date**: 2026-11-04
**Base path**: `/families/:familyId/custody`
**Auth**: All endpoints require `Authorization: Bearer <JWT>` header. Caller must be an active member of the family. Proposal/confirmation/change actions require `coParent` role.

---

## GET /families/:familyId/custody

Returns the active (or pending) custody arrangement for the family, plus any pending change request.

**Response 200**:
```json
{
  "arrangement": {
    "id": "uuid",
    "arrangement_type": "alternating_weeks",
    "config": { "reference_date": "2026-11-03", "parent_a_user_id": "uuid" },
    "expense_split_pct_a": 50,
    "legal_basis": "voluntary",
    "status": "active",
    "proposed_by_user_id": "uuid",
    "confirmed_by_user_id": "uuid",
    "proposed_at": "2026-11-01T10:00:00Z",
    "confirmed_at": "2026-11-01T12:00:00Z",
    "today_turno": {
      "parent_user_id": "uuid",
      "display_name": "Mamá"
    }
  },
  "pending_change_request": null
}
```

`today_turno` is `null` for `custom` and `flexible` types, and when status is `pending`.
`arrangement` is `null` when no arrangement exists.

**Response 404**: Family not found or caller not a member.

---

## POST /families/:familyId/custody

Propose a new custody arrangement (only allowed when no `active` or `pending` arrangement exists).

**Request body**:
```json
{
  "arrangement_type": "alternating_weeks",
  "config": { "reference_date": "2026-11-03", "parent_a_user_id": "uuid" },
  "expense_split_pct_a": 60,
  "legal_basis": "voluntary"
}
```

`expense_split_pct_a` optional (defaults to 50). `legal_basis` optional.

**Response 201**:
```json
{
  "id": "uuid",
  "status": "pending"
}
```

**Response 409**: An active or pending arrangement already exists.
**Response 403**: Caller does not have `coParent` role.
**Response 400**: Validation error (invalid type, bad config shape, split out of range).

---

## POST /families/:familyId/custody/confirm

Confirm the pending arrangement (only the other co-parent, not the proposer, can confirm).

**Request body**: empty `{}`

**Response 200**:
```json
{
  "id": "uuid",
  "status": "active"
}
```

**Response 404**: No pending arrangement found.
**Response 403**: Caller is the proposer (cannot self-confirm) or lacks `coParent` role.

---

## POST /families/:familyId/custody/cancel

Cancel the pending arrangement (only the proposer can cancel before confirmation).

**Request body**: empty `{}`

**Response 200**:
```json
{ "cancelled": true }
```

**Response 404**: No pending arrangement found.
**Response 403**: Caller is not the proposer.

---

## POST /families/:familyId/custody/change-request

Submit a change request against the active arrangement.

**Request body**:
```json
{
  "new_arrangement_type": "fixed_days",
  "new_config": { "parent_a_days": [1,2,3], "parent_b_days": [4,5] },
  "new_expense_split_pct_a": 55,
  "new_legal_basis": null
}
```

`new_expense_split_pct_a` and `new_legal_basis` are optional (null = keep existing).

**Response 201**:
```json
{
  "id": "uuid",
  "status": "pending"
}
```

Any previously pending change request for this family is automatically cancelled.

**Response 404**: No active arrangement to change.
**Response 403**: Caller lacks `coParent` role.

---

## PATCH /families/:familyId/custody/change-request/:requestId

Approve or reject a pending change request (only the co-parent who did NOT submit it).

**Request body**:
```json
{
  "action": "approve"
}
```

`action` must be `"approve"` or `"reject"`.

**Response 200** (approve):
```json
{
  "request_id": "uuid",
  "status": "approved",
  "new_arrangement_id": "uuid"
}
```

**Response 200** (reject):
```json
{
  "request_id": "uuid",
  "status": "rejected"
}
```

**Response 404**: Change request not found or not pending.
**Response 403**: Caller is the requestor (cannot self-approve) or lacks `coParent` role.
**Response 400**: Invalid `action` value.
