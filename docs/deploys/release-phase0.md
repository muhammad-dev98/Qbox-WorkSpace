# Release: Phase 0 (trust the numbers)

Backend branch `release/phase0-2026-11-15` (not merged to `main`, not pushed to `main`). Panels branch `release/phase0-2026-11-15`.

## What ships
- Backend: migration `shipping.0041_fee_rule_platform_fee` (creates `shipping_feerule`, seeds the global 500 halala rule, sets the Aramex rule's fixed markup 500 -> 0). New endpoints: `GET /api/v1/finance/revenue-reconciliation/`, `GET /api/v1/finance/money-flags/`, `GET /api/v1/merchant-shipping/charges/`, report kind `charges`. `charge` on merchant and back-office shipment rows. `include_test` on `/dashboard/super-admin/` and `/api/v1/admin/revenue/`.
- New settings (default OFF): `shipping.packs_enabled`, `shipping.credit_balance_enabled`. **Going live closes prepaid packs and the credit balance for every merchant** (owner decision D2). No data is touched.
- Panels: merchant (charge on shipment rows/detail, Payments and invoices from the ledger, packs/credit UI hidden), super admin (Include test data, Revenue reconciliation, Money flags, charged column).
- No new environment variables.

## Order
1. Local: regression green (fresh database), staging E2E green, `git tag release-<date>-<time>`.
2. VPS: disk < 85 %, load normal. Backup: `pg_dump -Fc` to `/root/backups/manual/phase0-prod-<tag>.dump`, size > 0 and `pg_restore -l` lists the tables.
3. Backend: push the release branch (not `main`); on the VPS `git fetch origin release/phase0-2026-11-15 && git reset --hard FETCH_HEAD`, then `QBOX_DEPLOY_POST_PULL=1 QBOX_DEPLOY_PREV_SHA=<previous sha> ./deploy.sh` (it tags the running images `:rollback`, takes its own pre-migration backup, migrates, health-gates, rolls back by itself).
4. Backfill on production: `backfill_platform_fee_ledger` dry run, then `--apply` (live shipments only, the three imported shipments excluded): expected no-op, there are no paid live shipments.
5. Panels: build locally with `NEXT_PUBLIC_API_BASE_URL=https://backend.qbox.sa`, `rsync` to `/var/www/qbox-panels/<app>/releases/<id>/`, `activate-release.sh <app> <id> <url>` (health check and symlink rollback built in).
6. Health: `/health/ready/`, the three sites, `deploy.log`, container logs for 2 minutes.

## Rollback
- Panels: `ln -sfn <previous release> current` (activate-release.sh does it on a failed health check).
- Backend: `deploy.sh` rolls back by itself on a failed health gate. By hand: reset to the previous sha, re-tag `:rollback` images, `docker compose up -d`.
- Migration: `manage.py migrate shipping 0040` restores the 500 markup on the Aramex rule and drops `shipping_feerule` (rehearsed on staging, both directions). Restore the dump only if data were corrupted.
