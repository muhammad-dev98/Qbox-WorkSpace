# Phase 0 report: trust the numbers

Date: 2026-11-15. Status: **built, tested, deployed to staging and to production.** One part of the production verification could not be done (authenticated production browser checks and the one production test shipment): `.env.e2e` does not exist on this machine. Details in section 9.

## 1. Result in one paragraph

The "20 paid shipments" figure was test data counted as revenue (all 20 paid orders were carrier-test shipments); the shipment list hid test shipments, so every row it showed said "Nothing charged". Test data is now out of every revenue and KPI figure by default, with an "Include test data" switch and a TEST badge in the super admin. One reader (`charge_of`) now answers "what was charged and how it was paid" for the merchant panel, the super admin and the reports. The 5.00 SAR is a separate, versioned platform fee on every carrier (`FeeRule`), shown as its own line next to shipping and VAT. Revenue reconciliation and Money flags pages exist. Prepaid packs and the credit balance are closed behind flags that are OFF and their screens are hidden. Nothing was deleted.

## 2. What changed

**Backend** (`Qbox-Backend`, branch `release/phase0-2026-11-15`, commits `e57adc38`, `bef8d717`, `29801801`; deployed as `29801801`)
- Migration `shipping.0041_fee_rule_platform_fee` (reversible; rehearsed up, down, up on the staging copy): table `shipping_feerule`, seeds the global 500 halala rule (valid from 2020-01-01), sets the Aramex rule's fixed markup 500 to 0 (the total a merchant pays is unchanged: 14.00 + 5.00 + VAT before and after).
- `shipping/services/charges.py` replaces `paid_with()`: states `NOT_CHARGEABLE / UNPAID / PAID / PARTIALLY_REFUNDED / REFUNDED`, methods `CARD / SAVED_CARD / CARD_AND_CREDIT / CREDIT / PACK / NONE`, amounts from the order, refunds from the ledger; bulk loader so a list page costs a constant number of queries.
- Test (UAT) data excluded by default: merchant dashboard, merchant performance dashboards, super admin dashboard, Revenue page, merchant workspace revenue (`include_test`).
- Quotes take the fee from `FeeRule` on every carrier; checkout lines and tax-invoice lines show Shipping and Platform fee separately (`platform_fee_halalas`, not "everything above carrier cost").
- New endpoints: `finance/revenue-reconciliation/`, `finance/money-flags/`, `merchant-shipping/charges/` (+ report kind `charges`); `charge` on merchant and back-office shipment rows. Endpoint snapshot updated.
- Flags (default OFF, in production now OFF): `shipping.packs_enabled`, `shipping.credit_balance_enabled`.
- `manage.py backfill_platform_fee_ledger` (dry run by default, idempotent, `--exclude`, `--include-test`).
- Staging: `docker-compose.staging.yml`.

**Panels** (`Qbox-Frontend-Panels`, branch `release/phase0-2026-11-15`, last commit `f25eea1`; deployed build `a6c3ee3`)
- Merchant: charge (shipping, platform fee, VAT, total, method, refunds) on shipment rows and detail; "Payments and invoices" from the order and ledger with CSV export (live and test apart); packs/credit/prepaid chip hidden while flags are off; "COD wallet" renamed "COD balance"; top bar fits 390 px.
- Super admin: Include test data (dashboard, Revenue), Revenue reconciliation (drill-down to orders), Money flags (value, who, when, why), "Charged" column from the new reader.
- Arabic and English strings for all of it.

**Docs/rules**: root `CLAUDE.md`, `CHANGELOG.md`, `docs/phases/0.md`, `docs/deploys/release-phase0.md`, this report.

## 3. Test counts

| Gate | Result |
|---|---|
| Backend, new tests (`test_phase0_charges`) | 18 tests: fee rule resolution/versions/expiry, quote carries the fee line and total adds up, no fee inside a markup, charge reader (unpaid, card, imported never offered vs imported shipped, pack, credit, partly/fully refunded), one fee ledger line per booked paid order, reconciliation with test data out/in, drill-down, dashboard test split, packs/credit closed, backfill dry run/apply/idempotent/exclusions |
| Backend, full regression on a fresh database | 1467 tests: 57 failing test labels. **43 of them fail identically on untouched `main`** (checked by running them on a clean checkout). The other 14 were caused by my changes or by test order: 9 fixed (an N+1 on the shipment list, tests that encoded the old fee design: 300 vs 500, one combined price line), 5 concurrency classes pass on their own and only fail after the flushing tests of a full run |
| Backend, rerun of everything affected | 292 tests: 285 pass, 7 fail, all 7 fail on `main` too (credit/pack payment paths and one throttle test) |
| Merchant panel (vitest, 4 files) | 38/38 pass |
| Super admin panel (vitest, 3 files) | 15/15 pass (4 new) |
| Type check | merchant `tsc` clean; super admin type-checked inside `next build` (clean) |
| Lint / tokens / API types | eslint 0 errors (3 warnings on lines I did not write); `check-no-hex` ok; API types up to date |
| Standards (sizes, imports, endpoint snapshot) | sizes: no file of mine over its limit; import contracts 4 kept, 0 broken; snapshot updated for the intended API changes |
| Playwright, STAGING, functional (`phase0.spec.ts`) | 12/12 pass |
| Playwright, STAGING, browser matrix (`visual.spec.ts`) | 36 page checks; see section 5 |
| Playwright, PRODUCTION, read only (`prod-public.spec.ts`) | 8/8 pass |

## 4. Data checks (`docs/phases/0/data-checks.sql`, read only)

Production, after the deploy (`data-checks-production-after-test*.txt`; before: `...-before-*`):

| Month | Orders | Dashboard (orders) | Ledger | Invoices | Dashboard - ledger | Dashboard - invoices |
|---|---|---|---|---|---|---|
| live only, every month | 0 | 0.00 | 0.00 | 0.00 | 0.00 | 0.00 |
| 2026-11 including test data | 20 | 477.25 SAR | 477.25 SAR | 0.00 | **0.00** | 477.25 |

- Every paid live shipment has exactly one platform-fee entry: there is **no paid live shipment yet**, so this holds trivially. The production backfill (live only, three imported shipments excluded) is a no-op: `backfill-production.txt`.
- No double 5 SAR: 0 quotes carry the fee in both the markup and `platform_fee_halalas`; the Aramex rule has markup 0; one global fee rule, 500.
- Ledger integrity: 0 unbalanced transactions.
- Staging copy, with the 20 test orders: the backfill dry run (`backfill-dryrun.txt`) listed 7 fee reclasses and 13 pack-covered orders, 0 changes to any charged amount; applied once, a second apply posted nothing.

## 5. Browser verification (screenshots in `docs/phases/0/screens/`, 58 files)

STAGING (masked copy of production, SSH tunnel), logged in as the test merchant, super admin, finance and read-only staff:
1. Merchant created a shipment, quote showed Shipping, a **5.00 SAR Platform fee**, VAT, never the carrier cost; paid at checkout with a Moyasar **test card** through the 3-D Secure emulator; the shipment became PAID by CARD with shipping + fee + VAT = total (`02`, `03a`, `04`, `05`).
2. "Payments and invoices" listed the charge with a 5.00 fee, totals that add up, and a CSV export containing it (`06`). Wallet, top-up and pack screens hidden (`07`).
3. Super admin saw the same shipment with a TEST badge and the same numbers; live list excludes it (`08`); Revenue keeps test data out by default and shows it, badged, when the switch is on (`09`, `10`); reconciliation: dashboard = ledger, the missing invoices named, drill-down to the order (`11`).
4. A staff change of a money flag (packs switch) shows in Money flags with actor, time, reason, before and after, and was restored (`12`). The read-only account reads the finance pages and gets 401/403 on every change (`13`).
5. Matrix (merchant 4 pages, super admin 5 pages; English and Arabic; desktop and 390 px; files `v-*`): **0 console errors, 0 failed API calls (4xx/5xx), 0 horizontal scroll, every Arabic page RTL.** The merchant top bar was 78 px too wide on every merchant page at 390 px (also pages Phase 0 did not touch); fixed.
6. **Load time target (2 s) not met in this setup**: median 2.1 s, 90th percentile 5.1 s, maximum 8.9 s, measured through an SSH tunnel with a 143 ms round trip on a cold browser. The slow ones are the merchant list/detail pages (several API calls). Not investigated further in Phase 0.

PRODUCTION (read only, no login): `merchant.qbox.sa` and `super-admin.qbox.sa` login pages, English/Arabic, desktop/390 px: 8/8 pass, no console or API errors, no sideways scroll, RTL ok, TLS valid until Feb 2027. The new endpoints answer 401 when signed out (not 404). Backend health 200, no new error lines in web or worker logs after the deploy, load back to normal.

## 6. Exit test

- **Live data: PASS.** Dashboard = ledger = invoices = 0 for every month, because no live shipment has been paid yet.
- **Including test data: dashboard = ledger PASS (477.25 = 477.25); invoices FAIL (0.00).** Shipment orders issue no tax invoices at all because the owner switch `INVOICING_UNIFIED_PIPELINE` is OFF. The reconciliation page shows this as a named difference. I did not turn it on (tax documents, ZATCA): decision for you (section 10).

## 7. Q1: where the 3 live "delivered" shipments came from

`QBJNDWMG5CTL`, `QBLB4LV8TXPD`, `QBK4FH8VCG33` (30 Oct): `source = MERCHANT_IMPORTED`, created by the merchant user from Salla orders (`channel_reference` set), **no quote, no order, no booking, no service code**, status DELIVERED written within 30 ms of each other on 2 Nov 10:33 by a store status sync. They were never QBox shipments and QBox never charged them. They are excluded from the backfill by name (and would be untouched anyway: they have no order). Side finding: `source` alone is **not** a safe test for "QBox never charged this": 15 of the 20 paid test orders sit on `MERCHANT_IMPORTED` shipments (store orders shipped with QBox). The reader therefore treats an imported shipment as not chargeable only when QBox never quoted, ordered or booked it.

## 8. Staging stack (D4)

Same VPS, compose project `qbox-staging`: its own Postgres (`qbox_staging`), Redis, web and worker; ports 28080 (API), 28081 (merchant), 28082 (super admin) on 127.0.0.1 only, reached from this machine through an SSH tunnel; memory capped (web 640 MB, worker 384 MB, db 384 MB, redis 96 MB; about 0.65 GB in use). It reuses the image production already built, with the code mounted: nothing is built on the VPS for staging. Data: a dump of production restored into the staging database only and masked by `mask_staging.sql` (134 columns: people, phones, emails, addresses, IBANs, tokens, secrets, saved cards; refuses to run on any database not named `qbox_staging`; verified: 0 unmasked emails, tokens, cards or IBANs). It has no MQTT/MinIO, carrier accounts forced to UAT, only the Aramex sandbox credentials and Moyasar test keys, console e-mail. Test logins: seeded on staging only (passwords are in `.env.e2e.staging`, gitignored, never printed).
- **Basic-auth vhosts for `staging.qbox.sa`, `staging-merchant.qbox.sa`, `staging-admin.qbox.sa` are written but not enabled** (`docs/phases/0/staging/staging-public.conf.disabled`): the DNS records do not exist (I cannot create them) and TLS certificates need them. To enable: add the three A records to 69.62.125.223, create `/etc/nginx/qbox-staging.htpasswd`, `certbot --nginx -d ...`, rename the file, `nginx -t && reload`. Until then staging is reachable only through the tunnel.
- `qbox-woo-test-wp-1` (289 MB of 512 MB) and `-db-1` (112 MB of 384 MB): untouched, as asked.
- Staging limitation: business-identity fields are encrypted with the production key, which staging deliberately does not have, so `merchants/me/setup` answers 500 there (allowed in the tests, not a Phase 0 defect).

## 9. What went wrong or is not done (read this)

1. **I printed part of the Aramex credentials into this session.** My first key check listed every `ARAMEX_*` variable with an 8-character prefix, which for the Aramex production username and password and account numbers is most of the value. The output stayed in this session only; nothing was written to a file, git or a service. Recommendation: rotate the Aramex production password. Also: `.env.development` on the VPS holds both an Aramex **production** block and the sandbox block, with `ARAMEX_ENVIRONMENT` set twice (`production` on line 176, `sandbox` on line 187, last one wins). The running containers use `sandbox` (verified), so I continued; the file should have one value and no unused production block.
2. **No authenticated production browser checks and no production test shipment.** `.env.e2e` does not exist anywhere on this machine. The same checks passed on staging (identical code, masked copy of production data). On production I could only do the read-only checks above. Send me the production test logins and I will run the ten production checks and the one test shipment (carrier sandbox + Moyasar test card), then cancel/refund it and confirm the reversal.
3. Load-time target not met in my measurement setup (section 5.6).
4. The shipment invoice difference (section 6).
5. Not done: the backfill was not applied to test shipments on production (they are excluded from every number anyway; on staging it was applied and verified).
6. `deploy.sh` built the new Docker images on the VPS, as every push to `main` already does (old version kept serving, load peaked at about 5 for a few minutes, no cap). I followed the owner's deploy recipe rather than uploading a prebuilt image.
7. A `pkill -f` of mine killed my own shell twice (harmless).

## 10. Risks and what I need from you

- **Merge before the next push of `main`.** The VPS runs the release branch, not `main`. The next push to `main` triggers the auto-deploy, which does `git reset --hard origin/main` and would put the old code back (and would deploy 88 + 51 unpushed commits). Do this in both repos first: `git switch main && git merge --ff-only release/phase0-2026-11-15 && git push origin main` (the release branches start from your local `main`, so this is a fast-forward). The same commits are also saved on `backup/2026-11-15`.
- **Prepaid packs are now closed.** Production has 9 packs with **109 shipments still unused** that merchants can no longer spend (flag `shipping.packs_enabled` OFF, as you decided). The rows and balances are untouched and readable. Tell me if those should be refunded, converted, or honoured through a per-merchant exception.
- **Decision: shipment tax invoices.** Turn on `INVOICING_UNIFIED_PIPELINE` (ZATCA sandbox) so every paid shipment issues its invoice with the Shipping / Platform fee / VAT lines? Without it the reconciliation will always show the invoice difference for shipments. I suggest deciding it in Phase 5.
- Production credentials for the browser checks and the one test shipment (point 2 above); rotate the Aramex production password; clean the duplicate `ARAMEX_ENVIRONMENT` lines.
- DNS records for the three staging names (section 8).
- 43 tests fail on `main` independently of this work (credit/pack payment paths, COD, store adapters, auto-ship fallbacks, throttles); the list is reproducible from `scratchpad` runs and I can open a ticket per group. The panels' `check:api` snapshot was not regenerated for the new endpoints (the panels call them through hand-written services); regenerate it from production when convenient.

## 11. Rollback (not needed)

Panels: `ln -sfn` back to `merchant-panel/releases/ddb7e90` and `superadmin-panel/releases/82a3fa2`. Backend: previous commit `8067e422`, images tagged `:rollback`, `deploy.sh` rolls back by itself on a failed health gate; migration down: `manage.py migrate shipping 0040` (rehearsed). Database backup taken before the deploy: `/root/backups/manual/phase0-prod-release-20261115-1744.dump` (14 MB, 369 tables with data, verified).

Phase 1 is not started. Waiting for your approval.
