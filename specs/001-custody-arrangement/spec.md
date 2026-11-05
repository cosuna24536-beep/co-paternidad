# Feature Specification: Custody Arrangement Configuration

**Feature Branch**: `001-custody-arrangement`

**Created**: 2026-11-04

**Status**: Draft

**Input**: User description: "Feature 0: Custody Arrangement Configuration — sistema que permite a co-padres definir, proponer, confirmar y modificar su régimen de custodia (semanas alternas, días fijos, 5-2-2-5, personalizado o sin régimen fijo). La app ya tiene: familias, hijos, miembros con roles, gastos y calendario. No existe ninguna tabla ni lógica de custodia. El nuevo régimen debe: (1) mostrarse como banner en el dashboard con el turno actual, (2) requerir confirmación de ambos padres para activarse, (3) permitir solicitar cambios via flujo de propuesta/aceptación, (4) definir el % de split de gastos."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Configure Initial Custody Arrangement (Priority: P1)

A co-parent (usually the one who set up the family) wants to establish the custody régimen for their family. They select a custody type, configure its parameters (which days, which weeks, etc.), and propose it to their co-parent. The régimen only becomes active once both co-parents confirm it.

**Why this priority**: Without a custody arrangement, the dashboard shows no turno banner, expenses have no default split %, and the calendar cannot color-code custody periods. This is the foundational configuration that unlocks all dependent features.

**Independent Test**: Can be tested end-to-end by: (1) one user proposing a custody arrangement, (2) verifying it appears as "pending confirmation" in the app, (3) the co-parent confirming it, (4) verifying it transitions to "active" and the dashboard shows the turno banner.

**Acceptance Scenarios**:

1. **Given** a family with two co-parent members and no active custody arrangement, **When** a co-parent selects "Semanas Alternas" and submits, **Then** the arrangement is saved with status "pending" and a notification is sent to the other co-parent to confirm.
2. **Given** a pending custody arrangement, **When** the co-parent opens the confirmation screen and taps "Confirmar", **Then** the arrangement status changes to "active" and the dashboard immediately shows the turno banner.
3. **Given** an active custody arrangement, **When** any family member opens the dashboard, **Then** a banner displays the current custody régimen type and whose turno it is today.
4. **Given** a family with only one member (no co-parent yet), **When** a co-parent tries to propose an arrangement, **Then** the system informs them they need to invite their co-parent first.

---

### User Story 2 - View Current Custody Status on Dashboard (Priority: P2)

Both co-parents want to see at a glance, on the dashboard, whose turn (turno) it is today and what custody régimen they have agreed upon, without having to navigate anywhere.

**Why this priority**: The turno banner is the most visible daily-use benefit of configuring custody. It provides immediate value every time the app is opened, reinforcing the app's core value proposition of reducing co-parenting conflicts.

**Independent Test**: Can be tested independently by activating any custody arrangement and verifying the dashboard shows the correct turno for today, tomorrow, and a date 30 days in the future.

**Acceptance Scenarios**:

1. **Given** an active "Semanas Alternas" arrangement where Parent A has even weeks, **When** it is an even-numbered week, **Then** the banner shows "Turno de [Parent A]" with the arrangement type label.
2. **Given** an active "5-2-2-5" arrangement, **When** checking the banner on any day, **Then** the banner reflects the correct parent for that day according to the 5-2-2-5 rotation.
3. **Given** an active "Flexible" arrangement (no fixed schedule), **When** viewing the dashboard, **Then** the banner shows the arrangement type as "Sin régimen fijo" without a turno calculation.
4. **Given** no active custody arrangement exists, **When** a co-parent views the dashboard, **Then** a prompt card invites them to configure their custody arrangement.

---

### User Story 3 - Request a Change to Existing Custody Arrangement (Priority: P3)

A co-parent wants to propose modifying their current custody arrangement — for example, switching from "Semanas Alternas" to "Días Fijos" after a change in work schedules. They submit a change request, and it must be approved by the other co-parent before taking effect.

**Why this priority**: Life circumstances change. The change request flow ensures both parents have equal agency to propose modifications while preventing unilateral changes to legally significant agreements.

**Independent Test**: Can be tested by: (1) with an active arrangement, one parent submits a change request with new parameters, (2) the other parent sees a notification and the pending request, (3) they approve or reject it, (4) the arrangement updates or stays unchanged accordingly.

**Acceptance Scenarios**:

1. **Given** an active custody arrangement, **When** a co-parent taps "Solicitar Cambio" and proposes a new arrangement type, **Then** a change request is created with status "pending" and the other co-parent is notified.
2. **Given** a pending change request, **When** the other co-parent approves it, **Then** the custody arrangement updates to the new configuration and both parents see the updated turno banner.
3. **Given** a pending change request, **When** the other co-parent rejects it, **Then** the original arrangement remains active and the requesting parent is notified of the rejection.
4. **Given** a pending change request, **When** a new change request is submitted, **Then** the previous pending request is automatically cancelled and replaced by the new one.

---

### User Story 4 - Configure Expense Split Percentage (Priority: P4)

When setting up or modifying a custody arrangement, co-parents can optionally configure the expense split percentage (e.g., 60/40 instead of the default 50/50). This split is then used as the default when logging shared expenses.

**Why this priority**: Expense splits tied to custody arrangements reduce friction when logging shared expenses, especially in arrangements where custody time is unequal and costs are proportionally divided.

**Independent Test**: Can be tested by configuring an arrangement with a 70/30 split, logging a new expense, and verifying the suggested split amounts pre-fill to 70% and 30% respectively.

**Acceptance Scenarios**:

1. **Given** the custody arrangement configuration screen, **When** a co-parent sets the split to 60/40, **Then** the arrangement saves with that split percentage.
2. **Given** an active arrangement with a 60/40 split, **When** a co-parent creates a new shared expense, **Then** the expense split fields pre-fill with 60% and 40% values based on who paid.
3. **Given** no split percentage is configured, **When** creating a shared expense, **Then** the split defaults to 50/50.

---

### Edge Cases

- What happens when both co-parents submit a change request simultaneously? The system should accept the first one and reject the second with a message that a pending request already exists.
- What happens when a co-parent is removed from the family while a custody arrangement is active? The arrangement should be archived and the remaining parent notified to reconfigure.
- What happens when custody type is "Flexible" and turno calculation is attempted? The system must skip turno calculation and show "Sin régimen fijo" without error.
- What happens when a "Días Fijos" arrangement has no days selected? The form must prevent submission with a validation message.
- What happens if the custody arrangement is pending and the proposing parent changes their mind? They must be able to cancel their own proposal without co-parent approval.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST allow a co-parent to propose a custody arrangement from one of five types: Semanas Alternas, Días Fijos, 5-2-2-5, Personalizado, or Sin Régimen Fijo.
- **FR-002**: System MUST require confirmation from the second co-parent before a proposed arrangement becomes active.
- **FR-003**: System MUST calculate and display whose turno it is today on the dashboard for all arrangement types except "Sin Régimen Fijo".
- **FR-004**: System MUST display a persistent banner on the dashboard showing the active custody arrangement type and current turno.
- **FR-005**: System MUST show a setup prompt on the dashboard when no custody arrangement has been configured.
- **FR-006**: System MUST allow any co-parent to submit a change request for the active custody arrangement.
- **FR-007**: System MUST require approval from the other co-parent before a change request takes effect.
- **FR-008**: System MUST notify the co-parent (via in-app notification) when a custody proposal or change request requires their action.
- **FR-009**: System MUST allow co-parents to configure an expense split percentage (1–99) on any custody arrangement, defaulting to 50/50 when not set.
- **FR-010**: System MUST surface the custody split % as the default suggested split when creating a new shared expense.
- **FR-011**: System MUST allow the proposing co-parent to cancel a pending proposal before the other parent has acted on it.
- **FR-012**: System MUST only allow one pending change request at a time per family; a new request supersedes any existing pending one.
- **FR-013**: System MUST support an optional legal basis field (judicial agreement, voluntary agreement, informal) for record-keeping.

### Key Entities

- **Custody Arrangement**: The active or proposed custody régimen for a family. Attributes: régimen type, configuration parameters (days of week, start date for rotation), expense split percentage, legal basis (optional), status (pending / active / archived), proposer, proposed date, confirmed date, confirmed by.
- **Custody Change Request**: A proposal to modify an existing active arrangement. Attributes: requested arrangement type, new configuration parameters, new split %, requestor, request date, status (pending / approved / rejected / cancelled), response date, responded by.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Co-parents can configure and mutually confirm a custody arrangement in under 3 minutes total (combined time for proposer + confirmer).
- **SC-002**: The dashboard turno banner displays the correct parent for today with zero navigational steps — it must be visible without scrolling on the main dashboard.
- **SC-003**: 95% of families who complete the custody setup wizard reach an "active" arrangement without requiring support intervention.
- **SC-004**: Change requests are submitted and resolved (approved or rejected) within the same session for 80% of cases, measured by time between notification and response.
- **SC-005**: Expense split defaults derived from the custody arrangement reduce the time to log a shared expense by at least 30% compared to manually entering split amounts.

## Assumptions

- Both members of the family must have the `coParent` role in `family_members` to propose or confirm arrangements; `guardian` and `viewer` roles do not have this permission.
- The initial co-parent proposing the arrangement is the one who created the family (or any existing co-parent).
- Custody arrangement is per family (one arrangement per family at a time), not per child — all children in the family share the same régimen.
- The turno calculation for "Semanas Alternas" uses calendar weeks (Monday–Sunday), with the proposer's configured start week as the reference.
- The turno calculation for "5-2-2-5" follows the standard pattern: Parent A (5 days), Parent B (2 days), Parent A (2 days), Parent B (5 days), repeating.
- "Días Fijos" stores a bitmask of days of the week assigned to each parent; days not assigned to either parent are treated as flexible.
- "Personalizado" allows free-text description of the schedule with no automated turno calculation.
- Push notifications for proposal/confirmation use the existing FCM infrastructure (already in place via migration 013).
- This feature is for co-parents in Mexico; "semana" follows Mexican calendar conventions (week starts Monday).
- The expense split % applies to the balance calculation in the existing `expenses` and `family_members` tables.
