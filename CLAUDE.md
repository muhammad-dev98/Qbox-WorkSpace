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
- Staging (`qbox-staging`, own database, 127.0.0.1 ports) stays available for risky migrations and rehearsals. It is NOT a required gate (owner decision 2026-11-16). It never connects to the production database.
- Pushing `main` triggers the GitHub Actions auto-deploy. Do not push `main` unless the owner says so; the default is a hand deploy from the feature branch over SSH (`docs/PLAN.md` section 5). GitHub Actions only runs tests and builds the panel artifacts.
- Backup branches: `backup/2026-11-15` on both repos holds everything that was unpushed.

## Operating mode (owner decision 2026-11-16): development on production
- Production (VPS 69.62.125.223, merchant.qbox.sa, super-admin.qbox.sa) is the only environment that matters. Deploy straight to production once tests pass.
- Every deploy: production DB backup first (verify non-empty, keep the last 10) -> deploy -> health check -> authenticated browser checks on production with the test accounts -> roll back immediately on failure.
- Test accounts only, Aramex sandbox, Moyasar test keys, messages only to the allow-list, no printed secrets, no DROP/TRUNCATE/unscoped DELETE, never touch real merchants' charges, packs or COD.
- Test accounts (`is_test`) are created by a management command, can never approve real requests or count as an approver (server-side), and their data is excluded from live KPIs. Their credentials live only in `.env.e2e` on the agent machine (gitignored, never printed). The test super admin `e2e-superadmin` is enabled only for the duration of a test run, then disabled and its sessions revoked.
- One real super admin (the owner). Do not create another real super admin. **Solo owner mode** (maker-checker): when no other active, non-test staff member holds approve rights for an action, the super admin may self-approve with a written reason, a fresh authenticator check and an email alert to the owner; the audit entry is flagged "self-approved (solo mode)". As soon as a second eligible approver exists, two-person approval is enforced automatically for that action.
- Phases continue without waiting for approval. Stop and ask only for: real money or a real merchant's charges/packs/COD/settlement (the first real settlement needs the owner), a live key where a test key belongs or a step that would print a secret, DROP/TRUNCATE/unscoped DELETE or an irreversible migration, a failed backup or rollback, a business decision not covered in `docs/PLAN.md`, SSH/firewall/DNS/system-user changes. A failed exit test is fixed before the next phase.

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
- Tests (owner decision 2026-11-17): do NOT run tests on the dev machine and do not use CI. After the hand deploy, run the changed tests on the VPS: only the targeted test labels, `nice -n 19`, `--parallel 1`, never the full suite, and never against the production database (Django's own `test_` database only). Still never run builds of heavy assets or load tests on the VPS. If the VPS CPU load or steal rises (see `docs/PLAN.md` section 5 checks), stop the run. Panels are built on the dev machine.
- Before EVERY migration on the VPS: take a DB backup, check it is not empty, keep the last 10.
- No DROP / TRUNCATE / unscoped DELETE without the owner's approval in chat.
- No real carrier bookings, real card charges, or messages to real customers.
- Do not change SSH, firewall or users on the VPS without asking. If a deploy breaks a panel: roll back first, debug second.
- Read-only `SELECT`s against production are allowed in every phase (use a read-only transaction).

## Definition of done
- Targeted tests pass on the VPS after the hand deploy (see VPS safety). Deployed to production (backup first) and verified there in a real browser with the test accounts; staging is optional.
- Playwright E2E against the live URLs with test accounts; screenshots in `docs/phases/<phase>/screens/`.
- Audit events exist for every staff action tested. Runbook and CHANGELOG updated.
