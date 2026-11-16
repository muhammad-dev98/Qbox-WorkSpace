# Phase 1: how today's back-office roles map to the seven roles

Checked against production on 2026-11-16 with read-only `SELECT`s (no personal data printed).

## Result: nobody loses access

| Production fact | Count |
|---|---|
| Active role grants (`platform_core_platformrolegrant`, not revoked) | 0 |
| Staff rows (`staff_customstaff`) | 1 (no admin parent: already treated as retired before Phase 1) |
| Django superusers / super admins | 1 |

The super admin becomes **super owner** (every permission, nothing to configure). There are no other grants, so the new matrix removes nothing from anyone.
**Consequence to act on:** with one super admin there is nobody to be the second person for approvals (fee changes, refunds, money switches, manual adjustments,
role changes, break-glass). Before the first money change the owner should add a second super admin or a finance person (Super admin > Staff access).

## Mapping used by the guard (`platform_core/rbac.py`, `GRANT_TO_ROLE`)

| Stored grant (older or new name) | Counts as |
|---|---|
| `SUPER_ADMIN` (role `super_admin` or Django superuser) | super_owner |
| `FINANCE`, `FINANCE_APPROVER` | finance |
| `OPS_AGENT`, `OPERATIONS` | operations |
| `SUPPORT` | support |
| `KYB_REVIEWER`, `KYB_SENIOR_REVIEWER`, `COMPLIANCE_OFFICER` | kyb_reviewer |
| `HARDWARE_ENGINEER` | hardware_engineer |
| `READ_ONLY`, `OPERATIONS_VIEWER`, `AUDITOR`, `ANALYST_READONLY` | analyst_readonly |

Every one of the 13 stored role names maps to a role, so a grant can never leave someone without access. The older checks written before the matrix
(`HasPlatformRole`) keep working as a second layer, and keep their separation of duties: a `FINANCE` grant proposes, only a `FINANCE_APPROVER` grant (or the super admin) passes the
older approver-only checks (carrier settlements, disputes, reconciliation runs, refund approval). The new approvals inbox decides by the matrix and by person (maker is never the checker).

## What changes for a person who gets a grant later

* The matrix (Super admin > Roles and permissions) decides per area and action. Defaults are seeded by migration `0007_seed_permission_matrix`; editing a cell is a proposal a second super owner approves.
* Every refusal writes a `permission.denied` audit row with the role and the cell that was missing.
