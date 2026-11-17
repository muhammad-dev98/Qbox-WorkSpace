# Super admin Phase 1: foundations and visibility (2026-11-17)

Plan: [superadmin-phases.md](../../superadmin-phases.md), Phase 1. Modules finished: M16 Platform operations, M1 Control tower; foundations built: admin kit, cases engine, my queue, Ctrl K search, reporting layer.

## What shipped (all by hand to the VPS)
| Area | Where | Notes |
|---|---|---|
| Control tower | `/` in super admin; `GET /api/v1/admin/control-tower/` | Live data only. Shipments, revenue, charged, exceptions by problem group, carrier health (7 days), QBox fleet, money at risk (COD held 14+ days), work waiting, open alerts. Refreshes every minute. |
| Shared exception groups | `shipping/services/exception_groups.py` | One definition (exceptions, failed bookings, stuck, pickup late) used by the old queues page and the control tower. |
| Reporting layer | `platform_core.DailyStat`, `superadmins/services/reporting.py`, task `superadmins.refresh_daily_stats` hourly, command `backfill_daily_stats` | One row per Riyadh day, live data only. 90 days backfilled in production. |
| Platform operations | `/platform-ops`; `GET /api/v1/admin/platform-ops/` (+ `logs/`, `maintenance/`) | Health (database, cache, workers), queues, scheduled jobs, integration log (store and carrier webhooks), notification log (email), alerts, maintenance notice. |
| Platform alerts | `platform_core.PlatformAlert`, task `superadmins.evaluate_alerts` every 5 min | Rules: operations tasks overdue, emails stuck, store webhooks failing, carrier updates failing, many QBoxes offline. Opens, keeps and resolves by itself. In-app only (no email yet). |
| Cases engine and My queue | `platform_core.Case`, `CaseComment`; `/my-queue`; `/api/v1/admin/cases/...` | Create, assign, status (resolve needs a reason), comments, audit rows, overdue marker, open operations tasks listed. Writes behind `platform.cases_enabled` (OFF by default, see below). |
| Ctrl K search | top bar; `GET /api/v1/admin/search/` | Merchants, shipments (reference or tracking number), orders, QBoxes, cases, and the pages of the menu. Contact details masked. |
| Admin kit | `apps/superadmin-panel/src/admin-kit/` | Filters with date range, saved views, table helpers, Riyadh date formats, moved out of the merchants module. |
| Maintenance notice (merchant sync) | merchant panel banner; `GET /api/v1/platform-notice/` | Any signed-in user can read it; only a super admin sets it (audited). Off by default. |
| MinIO removed | compose, deploy.sh, requirements, settings, backup script | It had no caller and an empty volume. Its backup step had made a deploy stop. Container and volume removed on the VPS; the old backup script is kept as `backup-daily.sh.before-minio-removal`. |

## Not done in Phase 1 (honest list)
- Alert emails to the owner: alerts show in the control tower and Platform operations only.
- Asynchronous CSV exports (exports stay synchronous, up to 20,000 rows).
- Merchant home "Shipments need action" still uses its own logic; it will move to the shared groups in Phase 3.
- Cases flag `platform.cases_enabled` is OFF in production (a production setting change needs the owner's go-ahead).
- Maintenance notice was not switched on in production during testing (it would show to the real merchant).

## Verification
- Hand deploy with a verified database backup; backend health 200; migration `platform_core.0011` applied.
- Browser on super-admin.qbox.sa: control tower, Ctrl K, Platform operations (health, tabs). Production Playwright spec `e2e-prod/prod-superadmin-phase1.spec.ts` passed.
- Targeted tests on the VPS (throttled script `/root/qbox-ops/vps_test.sh`, 3.7 minutes, watchdog never triggered): 44 tests, 42 passed, 2 skipped by design, 2 failed for environment reasons, none in Phase 1 code. All 7 new Phase 1 tests, the route-policy test and the retired-routes test passed.
  - `test_file_sizes_within_limit_or_allowlisted`: the check script lists files with `git`, which is not in the container; it cannot run there (the 300-line limit was met: `core/celery.py` is 300).
  - `test_search_filter_and_order` (merchants): depended on the database's text collation; rewritten to be collation-independent (applies from the next deploy).
