# QBox — Agent Rules

Source of truth: this file and `docs/PLAN.md`. Repository boundaries and ownership are in `AGENTS.md`. Each repo keeps its own `AGENTS.md`.

## Business model
- QBox is a logistics platform like OTO, plus our own smart lockers (QBox devices).
- Merchants ship on QBox's negotiated carrier contracts (we buy at carrier cost, sell at our price). Merchants never see carrier cost or margin.
- Two revenue streams:
  1. Subscription plans (module-gated).
  2. A flat platform fee of 5.00 SAR on EVERY shipment, on EVERY carrier. It is a versioned `FeeRule` (default 500 halalas, valid_from), quoted and stored in
     `platform_fee_halalas`, shown as its own line (shipping + platform fee + VAT). It is never a markup inside a pricing rule and never hard-coded in UI or logic.
- Margin per shipment = sell price − carrier cost; the platform fee is tracked separately.
- NO WALLETS. The merchant pays for each shipment at checkout (shipping + 5 SAR fee + VAT) through the payment gateway (Moyasar, test mode in development).
  No label is created until payment succeeds. Prepaid packs and the credit balance are closed behind feature flags that are OFF
  (`shipping.packs_enabled`, `shipping.credit_balance_enabled`); their UI is hidden; their tables and data are kept and stay readable in super admin.
- COD: QBox collects COD from carriers and holds it. Each merchant has a COD balance (pending / available). Super admin creates settlements (maker-checker) that
  pay the balance to the merchant's verified IBAN. Fees are not deducted from COD unless staff record a manual adjustment with a reason.

## Apps
- Merchant panel: merchant.qbox.sa. Super admin: super-admin.qbox.sa. Backend: backend.qbox.sa (`Qbox-Backend`), panels in `Qbox-Frontend-Panels`.

## Environments (read this before touching the VPS)
- The VPS `69.62.125.223` runs the stack named `qbox-development` and it IS production: real merchants, one database (`qbox_development`). `dev.qbox.sa` is an alias of production.
- Staging (approved 2026-11-15): same VPS, its own compose project `qbox-staging`, own database, own ports on 127.0.0.1, basic auth, merchant data masked.
  It must never connect to the production database. Production data is copied in (masked), never the other way.
- Pushing `main` triggers the GitHub Actions auto-deploy. Do not push `main` unless the owner says so. Hand deploys over SSH follow `docs/PLAN.md` section 5.
- Backup branches: `backup/2026-11-15` on both repos holds everything that was unpushed.

## Non-negotiable engineering rules
1. Money is integer halalas, never floats. Currency on every money row.
2. Every money movement is an immutable ledger entry (the `financial_ledger*` double-entry ledger is THE ledger: extend it, never add a second one). Corrections are reversing entries.
3. Every staff action in super admin writes an audit event (`platform_core.AuditEvent`): actor, action, target, before, after, reason.
4. Money-moving staff actions (fee changes, refunds, payouts, credit notes, money flags) need maker-checker.
5. New features ship behind a feature flag, default OFF in production.
6. Every migration has a working reverse and is rehearsed on a copy of the DB before production.
7. Test mode only for gateways and carriers: Moyasar `sk_test_`/`pk_test_`, Aramex sandbox. A live/production key found in use is a stop-and-ask.
8. Test (UAT) shipments are excluded from every revenue/KPI number by default; super admin has an "Include test data" toggle with a TEST badge; the merchant panel never mixes test into live totals.
9. Every list: server-side pagination, filters, search, CSV export, empty/loading/error states.
10. Arabic + English (RTL), Asia/Riyadh display, UTC in the DB.
11. PDPL: mask phone/email/national ID in lists; full value only on detail with permission and audit.
12. No secrets in git, chat, logs or screenshots. Never print an env file or a key, not even a prefix.

## VPS safety
- NEVER run tests, builds of heavy assets or load tests on the VPS. Tests run on the dev machine (8 GB: one heavy job at a time) or in GitHub Actions.
- Before EVERY migration on the VPS: take a DB backup, check it is not empty, keep the last 10.
- No DROP / TRUNCATE / unscoped DELETE without the owner's approval in chat.
- No real carrier bookings, real card charges, or messages to real customers.
- Do not change SSH, firewall or users on the VPS without asking. If a deploy breaks a panel: roll back first, debug second.
- Read-only `SELECT`s against production are allowed in every phase (use a read-only transaction).

## Definition of done
- Unit and integration tests pass locally. Staging deployed and verified in a real browser, then production, per `docs/PLAN.md` section 6.
- Playwright E2E against the live URLs with test accounts; screenshots in `docs/phases/<phase>/screens/`.
- Audit events exist for every staff action tested. Runbook and CHANGELOG updated.
