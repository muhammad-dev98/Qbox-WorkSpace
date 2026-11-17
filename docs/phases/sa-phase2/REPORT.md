# Super admin Phase 2: merchant lifecycle (2026-11-17)

Plan: [superadmin-phases.md](../../superadmin-phases.md), Phase 2. Modules: M3 KYB and onboarding desk, M2 Merchants (finish), M17 Access and security (finish). All deployed by hand.

## What shipped
| Area | Where | Notes |
|---|---|---|
| Verification desk (M3) | `/verification`, `/verification/:id` | The earlier KYB review screens (queue, metrics, assign reviewer, per-document and per-section review, decision, merchant status, revisions, audit trail) restored from git history against the existing KYB API, retitled "Verification desk", linked from the merchant page ("Open in the verification desk") and from the control tower. They had been removed from the panel in the merchants clean-up; self-service merchants still need review. |
| Merchant health and churn (M2) | `platform_core.MerchantHealth`; job `superadmins.refresh_merchant_health` every 30 min; command `backfill_merchant_health` | 0-100 score from activity, stores, QBoxes, plan, verification and orders to fix; tiers healthy / attention / at risk / suspended; churn low / medium / high / dormant / new; segments. List column, filters (health, segment) and ordering; chip in the merchant header. |
| Account owners (M2) | `platform_core.MerchantOwner`; `POST merchants/<id>/owner/`, `merchants/owners/bulk/` | Owner column and filter (Mine, Unassigned), row selection and bulk "Assign owner", "Assign account owner" in the More menu. Needs `merchants.admin_actions_enabled`; audited per merchant. |
| Feature switches (M16/M17) | Platform operations > Feature switches; `GET/POST admin/platform-ops/switches/` | The owner turns the two staff features on or off (cases, merchant actions) with a reason; super admin only; audited. |
| Security center (M17) | `/security-center`; `GET admin/security-center/` | Checks: two-step sign-in for super admins, staff sessions, IP allow-list, approvals decided by their own maker, view-as-merchant sessions and break-glass, test accounts left enabled, refused actions, configuration safety (names only). Plus open staff sessions and recent view-as-merchant sessions. |
| Real client address | `platform_core/client_ip.py` | Behind nginx every audit row and session recorded the Docker gateway address (172.24.0.1), which also made the IP allow-list useless. The forwarded address is now trusted only when the direct peer is our own private proxy; a client cannot choose its address. Applies to new rows only. |
| Merchant panel sync | Activity log, tab "QBox" | A merchant now sees what QBox staff did to their account in plain words (suspended, reactivated, team access removed or restored, verified and activated, document and section reviewed). Internal notes, owners and staff reasons are never shown. |

## Findings on production the Security center now shows (for the owner)
- Two-step sign-in: 0 of 1 super admin has an authenticator app enrolled (My security).
- Configuration: `SECRET_KEY` is under 50 characters; `QR_SECRET_KEY_B64` is missing or the public default; `QBOX_STICKER_SIGNING_KEYS` is not set; Moyasar keys are test keys (expected in development).
- 7 staff sessions are open (before the staff-only filter, merchant-panel sessions were counted).

## Added to complete Phase 2 (second pass, same day)
| Area | Where | Notes |
|---|---|---|
| Review deadline | `kyb.review_sla_hours` (default 24); `GET admin/verification/summary/` | The desk shows a red banner when applications waited past the deadline, a "late" mark in the Age column, and the control tower has "Verifications past their deadline". |
| Documents to renew | Verification desk panel | Approved merchants whose latest document expired or expires within 30 days, worst first, linked to their documents. |
| Merchant expiry warning | Merchant panel banner | The merchant sees "A business document has expired / expires soon" with a link to review and renew. Shown only when something is due. |
| IP allow-list management | Security center | Per role: edit addresses or ranges (validated), with a reason; the super owner is never restricted; audited. |
| End sessions | Security center | End one staff session (never your own) or all unused for 7+ days; audited. |
| Secret rotation log | Security center | Seven secrets with last-rotated date, 90-day cycle and a "Mark rotated today" action with a reason. It records the date only; it does not rotate anything. |

## Re-scoped on purpose (not built, with the reason)
- **Credit limits:** QBox has no wallets or credit: merchants pay per shipment at checkout, so there is no balance to limit.
- **Per-merchant fee and price overrides:** they move money and only mean something once the quote and pricing engine enforce them; they are built with maker-checker in Phase 5 (Carriers and pricing) and Phase 6 (Plans and entitlements).
- **Per-merchant module and flag overrides:** need the entitlement engine (Phase 6) to be enforced on the server; a switch that is not enforced would only mislead staff.
- **Case-based KYB queue:** the desk uses the existing KYB assignment plus the new deadline; cases remain available for other work.

## Known gaps
- The restored KYB review screens are English only (they never had Arabic strings).
- The merchant expiry banner is covered by compile and deploy checks; no production merchant has a document near expiry to show it.

## Verification
- Hand deploy (database backup first; migration `platform_core.0012`). Browser on super-admin.qbox.sa: merchants list (health, owner, filters, selection), merchant header chip, verification desk and review workspace, security center, feature switches. Both staff switches were switched on by the owner's approval and tested in the browser: case created, assigned, commented and resolved (C-000001); bulk and single account-owner assignment; internal note; suspend dialog validation (the real merchant was not suspended). Production spec `e2e-prod/prod-superadmin-phase2.spec.ts` (no screenshots).
