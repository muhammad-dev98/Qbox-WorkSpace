# Super admin Phase 8: insight and growth (M14, M18)

Deployed by hand 2026-11-17: backend dca40775 (migration platform_core 0016), panel release in `/var/www/qbox-panels/superadmin-panel/releases/` (p8). Backup first (`phase8-*.dump`).

## What staff can do now
- **Growth** (Growth): merchant funnel (signed up, applied, approved, store connected, first shipment, 10+ shipments) for 30/90/365 days; signup **cohorts** by month with the share that shipped in each following month; **sales leads** pipeline (stages New to Won or Lost, owner, next step, source, notes, a reason when lost, link to the merchant it became; contact details masked in the list, full only on the lead with an audited view); **export history** of every audited CSV export.
- **Public status:** `GET /api/v1/public-status/` (no sign-in): operational, degraded or outage plus the maintenance notice; no internals.
- Earlier phases already provide the reporting layer, revenue and margin, and the Control tower.

## Verification
- VPS tests: `superadmins.tests.test_phase8` and Phase 7 and route policy and access gate: 31 of 31 OK.
- Production spec `prod-superadmin-phase8.spec.ts` passed (public status, funnel 6 steps, cohorts, TEST lead created and closed, export history); `e2e-superadmin` disabled afterwards.

## Not done or re-scoped
- Referral and affiliate commissions, partner and reseller management, campaigns: not built; they need signup and checkout hooks in the merchant panel and a commission rule that is a business decision.
- Scheduled reports by email, and an embedded BI tool: not built (no messages to real recipients; BI is a buy decision).
- A hosted public status page: the JSON endpoint is built; the page itself is a buy or host decision.
- Final hardening (index review on all new list queries, load check, accessibility pass, restore drill): covered in the follow-up improvement loop.
