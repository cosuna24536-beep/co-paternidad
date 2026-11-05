# Quickstart Validation Guide: Custody Arrangement Configuration

**Feature**: `001-custody-arrangement`
**Date**: 2026-11-04

## Prerequisites

- API running locally: `npm run dev` in `apps/api/`
- PostgreSQL running and migration `014` applied: `npm run migrate` in `apps/api/`
- Two test users (Parent A and Parent B) already in the same family with `coParent` role
- Two JWT tokens (one per test user) — obtain via `POST /auth/google` or `POST /auth/login`

## Scenario 1: Propose and Confirm a Semanas Alternas Arrangement

```bash
# 1. As Parent A — propose
curl -X POST http://localhost:3000/families/{familyId}/custody \
  -H "Authorization: Bearer {tokenA}" \
  -H "Content-Type: application/json" \
  -d '{
    "arrangement_type": "alternating_weeks",
    "config": {
      "reference_date": "2026-11-03",
      "parent_a_user_id": "{userA_id}"
    },
    "expense_split_pct_a": 50
  }'
# Expected: 201, { "id": "...", "status": "pending" }

# 2. As Parent A — verify GET shows pending
curl http://localhost:3000/families/{familyId}/custody \
  -H "Authorization: Bearer {tokenA}"
# Expected: arrangement.status = "pending", today_turno = null

# 3. As Parent A — attempt to self-confirm (should fail)
curl -X POST http://localhost:3000/families/{familyId}/custody/confirm \
  -H "Authorization: Bearer {tokenA}" \
  -d '{}'
# Expected: 403

# 4. As Parent B — confirm
curl -X POST http://localhost:3000/families/{familyId}/custody/confirm \
  -H "Authorization: Bearer {tokenB}" \
  -d '{}'
# Expected: 200, { "id": "...", "status": "active" }

# 5. As either parent — verify banner data
curl http://localhost:3000/families/{familyId}/custody \
  -H "Authorization: Bearer {tokenA}"
# Expected: arrangement.status = "active", today_turno.parent_user_id = one of the two parents
```

## Scenario 2: Request and Approve a Change

```bash
# 1. As Parent B — submit change request
curl -X POST http://localhost:3000/families/{familyId}/custody/change-request \
  -H "Authorization: Bearer {tokenB}" \
  -H "Content-Type: application/json" \
  -d '{
    "new_arrangement_type": "fixed_days",
    "new_config": {
      "parent_a_days": [1,2,3],
      "parent_b_days": [4,5]
    }
  }'
# Expected: 201, { "id": "...", "status": "pending" }

# 2. As Parent A — approve
curl -X PATCH http://localhost:3000/families/{familyId}/custody/change-request/{requestId} \
  -H "Authorization: Bearer {tokenA}" \
  -H "Content-Type: application/json" \
  -d '{ "action": "approve" }'
# Expected: 200, { "status": "approved", "new_arrangement_id": "..." }

# 3. Verify arrangement updated
curl http://localhost:3000/families/{familyId}/custody \
  -H "Authorization: Bearer {tokenA}"
# Expected: arrangement.arrangement_type = "fixed_days", status = "active"
```

## Scenario 3: Flutter Dashboard Banner (device test)

1. Build and install on S22: `/deploy-local`
2. Log in as Parent A — dashboard should show the custody setup prompt card
3. Navigate to custody setup, propose "Semanas Alternas"
4. Log in as Parent B on A55, see notification badge on dashboard
5. Navigate to custody screen, tap "Confirmar"
6. Both devices: dashboard now shows the turno banner with the correct parent's name

## Expected Outcomes Summary

| Scenario | Pass Condition |
|----------|---------------|
| Propose arrangement | 201 response, status = pending |
| Self-confirm blocked | 403 response |
| Co-parent confirms | 200 response, status = active |
| Dashboard turno | today_turno shows correct parent_user_id |
| Change request + approve | New arrangement_type reflected in GET |
| Flexible type turno | today_turno = null (no calculation) |
| Expense split default | New expense form pre-fills split from arrangement |

## See Also

- [Data Model](./data-model.md) — table schemas and state transitions
- [API Contract](./contracts/custody-api.md) — full endpoint reference
- [Spec](./spec.md) — acceptance scenarios per user story
