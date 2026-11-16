QBox: Claude Code Execution Plan

Merchant panel upgrade + industry-grade Super Admin

Merchant panel: https://merchant.qbox.sa
Super Admin: https://super-admin.qbox.sa
Production VPS: root@69.62.125.223 (manual deploy over SSH)
0. How to use this file
Put this file in the repo root as docs/PLAN.md. Copy section 1 into the repo's CLAUDE.md so the agent reads the rules every session.
Start Claude Code in the repo and paste the Master prompt (section 2).
Then run one Phase prompt at a time (section 4). Don't start the next phase until the current one passes its exit test and you have approved it.
Answer the Open decisions (section 6) before Phase 2. Phases 2, 3 and 5 depend on them.
1. Standing rules for the agent (copy into CLAUDE.md)
markdown
# QBox — Agent Rules

## Business model (source of truth)
- QBox is a logistics platform like OTO, plus our own smart-locker hardware ("QBox" devices).
- Merchants ship using QBOX'S negotiated carrier contracts (we buy at carrier cost, sell at our price).
- Two revenue streams:
  1. Subscription plans (monthly/annual, module-gated like OTO: Free / Starter / Scale / Pro + add-ons).
  2. Flat platform fee of 5 SAR on every shipment (stored as a configurable fee rule, default 5.00 SAR,
     never hard-coded in UI or business logic).
- Margin per shipment = sell price − carrier cost; platform fee is tracked separately.
- NO WALLETS. The merchant buys each shipment at checkout (shipping price + 5 SAR fee + VAT) through the
  payment gateway. No label is created until the payment succeeds. Remove/hide any wallet or top-up UI.
- Subscriptions are billed separately (recurring card payment). Plans do NOT include free shipments:
  the 5 SAR fee is always charged.
- COD: QBox collects COD from carriers and holds it. Every merchant has a COD BALANCE
  (collected and not yet paid out). Super admin creates SETTLEMENTS that pay the balance to the merchant's
  verified IBAN. Shipping fees are NOT deducted from COD (the merchant has already paid at purchase) unless
  a staff member records a manual adjustment with a reason.

## Apps
- Merchant panel: merchant.qbox.sa  (improve, don't break existing flows)
- Super admin:    super-admin.qbox.sa (build to industry level)

## Non-negotiable engineering rules
1. Money is integer halalas (or DECIMAL(12,2)), never floats. Currency field on every money row.
2. Every money movement is an immutable ledger entry (no UPDATE/DELETE on ledger rows; corrections = reversing entries).
3. Every staff action in super admin writes an audit log row: actor, action, target, before, after, reason, IP, timestamp.
4. Money-moving actions (fee changes, refunds, payouts, credit notes, flag changes that move money) require
   maker-checker: one staff member proposes, a different one approves.
5. Every new feature ships behind a feature flag, default OFF in production.
6. Every DB migration has a working down/rollback and is tested on a copy of the DB before production.
7. Never run test suites, builds of heavy assets, or load tests on the production VPS (CPU cap incident).
   Build locally/CI; ship artifacts.
8. OPERATING MODE (since 2026-11-16): development on production. Production is the only environment that matters; deploy there after tests pass (backup first, health check, authenticated browser checks with test accounts, roll back on failure). Staging (`qbox-staging`) exists for risky migrations and is not a required gate. See CLAUDE.md "Operating mode" for solo owner mode, test accounts and the stop-and-ask list.
9. No secrets in the repo. Use .env files outside git; add .env.example with placeholders.
10. Every superadmin list: server-side pagination, filters, search, CSV export, empty/loading/error states.
11. Arabic + English (RTL support), Asia/Riyadh timezone for display, UTC in DB.
12. PDPL: mask phone/email/national ID in lists; full value only on detail view with permission + audit.

## VPS safety rules (development phase)
- You may deploy to the VPS yourself after tests pass. Keep the deploy runbook (docs/PLAN.md section 5).
- Before EVERY migration on the VPS: take a DB backup and check that it isn't empty. Keep the last 10 backups.
- Never run destructive SQL (DROP, TRUNCATE, DELETE without WHERE) unless I approve it in chat.
- Use the carrier sandbox and the payment gateway's test mode for all tests. Never create real carrier bookings or real card charges.
- Never send WhatsApp/email/SMS outside the test recipient allow-list.
- Never print or commit secrets. Never change SSH, firewall or user settings on the VPS without asking me.
- If a deploy breaks a panel: roll back first, debug second.

## Definition of done (every task)
- Unit + integration tests pass locally (never on the VPS).
- Deployed to production (backup first) and verified in a real browser on merchant.qbox.sa and super-admin.qbox.sa with the test accounts; roll back at once on failure.
- Playwright E2E run from the agent machine against the live URLs, using test accounts.
- Audit log entries appear for every staff action tested.
- Docs: runbook updated in docs/runbooks/<module>.md and CHANGELOG.md.
2. Master prompt (paste first; the kickoff version is in section 10)
text
You are the lead engineer for QBox. Read CLAUDE.md and docs/PLAN.md fully before doing anything.

Goal: improve the merchant panel (merchant.qbox.sa) and complete the super admin (super-admin.qbox.sa)
to industry level, phase by phase, following docs/PLAN.md. Each phase: build → test → deploy to the VPS
by hand over SSH → verify in the browser → report.

Start with PHASE R (Reconnaissance) only. Do not write feature code yet.
At the end of each phase, give me:
1. What changed (files, migrations, flags)
2. Test results (unit, integration, E2E) with counts
3. Browser verification results, with screenshots for each checklist item
4. Exit test result: PASS/FAIL with evidence
5. Risks and anything you need me to decide
Then STOP and wait for my approval before the next phase.
3. Execution loop for every phase
1. Plan     → write docs/phases/<phase>.md: tasks, schema changes, endpoints, screens, tests.
2. Build    → branch phase-<n>-<name>; small commits.
3. Test     → unit + integration locally; fix until green.
4. Deploy   → manual SSH deploy to the VPS (section 5), with a DB backup first.
5. Verify   → Playwright E2E + manual browser checks on both live panels (section 6), with screenshots.
6. Fix      → repeat 2–5 until every check passes.
7. Report   → format from the master prompt; update CHANGELOG + runbook; STOP for my approval.
4. Phase prompts
PHASE R — Reconnaissance (1–2 days)
text
Phase R. Read-only. No code changes, no production writes.

1. Map the codebase: framework(s), backend, DB, queue/workers, MQTT broker for lockers, carrier integrations,
   payment gateway, ZATCA module, notification providers, existing feature-flag system, auth.
2. Map the VPS (read-only): ssh root@69.62.125.223 — OS, process manager (pm2/systemd/docker), nginx sites,
   ports, DB location, disk/CPU/RAM, existing backups, cron jobs, SSL expiry, how the current deploy works.
   Use SSH key auth. If only password login works, tell me. Don't put passwords in files or scripts.
3. Browse merchant.qbox.sa and super-admin.qbox.sa with the test accounts I give you.
   Screenshot every page; list every broken link, console error, failed network call, slow page (>2s),
   and RTL/translation issue.
4. Reproduce the known revenue bug: the dashboard shows 20 paid shipments while every shipment row says
   "Nothing charged". Find the root cause in code and data. Don't fix it yet.
5. List every place the 5 SAR fee, carrier cost, or sell price is calculated or hard-coded.
6. Check whether a staging environment exists. If not, propose the cheapest safe setup
   (separate DB + subdomains staging-merchant.qbox.sa / staging-admin.qbox.sa).

Deliverable: docs/phases/R-recon.md with an architecture diagram (mermaid), a page inventory for both panels,
a bug list ranked by severity, a deploy method description, and a gap list against this plan.
Exit test: I can read the report and understand the whole system without opening the code.
PHASE 0 — Trust the numbers (1–2 weeks)
text
Phase 0: Money ledger and revenue correctness.

Superadmin + backend:
- Create `ledger_entries` (immutable): id, merchant_id, shipment_id?, invoice_id?, type
  (platform_fee, carrier_charge, sell_charge, subscription, refund, cod_collected, cod_remitted,
  cod_paid_out, credit_note, adjustment), amount_halalas, currency, direction (debit/credit),
  reason, actor_id, created_at, reversal_of?.
- Create `fee_rules`: id, name, type (flat|tiered), amount, tiers JSON, valid_from, valid_to, scope (global|plan|merchant).
  Seed: global flat 5.00 SAR per shipment.
- Write a shipment charge pipeline: on shipment creation, write a sell_charge, a carrier_charge (cost) and a platform_fee
  as ledger rows in one DB transaction (idempotency key = shipment_id + type).
- Fix the "20 paid vs Nothing charged" bug from its root cause. Write a backfill script for historical shipments
  that is idempotent and dry-run first. Show me the dry-run output before running it.
- Point the dashboard revenue, the shipment-list "charged" column and invoices at the ledger only.
- Super admin page "Revenue reconciliation": per month, dashboard total vs ledger total vs invoice total, with the differences highlighted.
- Super admin page "Money flags": auto-ship, COD, wallet top-up. Show the current state, who changed it, when, and why.

Merchant panel:
- Shipment list: show sell price, 5 SAR platform fee and total charged per row, all from the ledger.
- Billing page: transaction history from ledger (filter, CSV export).

Tests:
- Unit: fee rule resolution, halala math, idempotency, reversal entries.
- Integration: create shipment → 3 ledger rows; cancel shipment → reversing rows.
- E2E: create a test shipment as the test merchant; check that the merchant panel and the superadmin show the same numbers.

Browser verification:
- merchant: shipment row shows non-zero charges; billing totals match the sum of rows.
- super-admin: reconciliation page shows 0 difference for every month after backfill.
Exit test: dashboard revenue == ledger == sum of invoices, for every month.
PHASE 1 — Access control and audit (2 weeks)
text
Phase 1: Staff RBAC, 2FA, audit, maker-checker.

- Roles: super_owner, finance, operations, support, kyb_reviewer, hardware_engineer, analyst_readonly.
  Permission matrix stored in DB (resource × action). Admin page to view/edit the matrix (super_owner only, audited).
- Enforce permissions server-side on every superadmin endpoint (not just hiding buttons). Add a test that
  calls every route as every role and checks the result against the matrix.
- Mandatory TOTP 2FA for all staff; recovery codes; session list with "revoke"; optional IP allow-list per role.
- `audit_logs` (append-only): actor, role, action, entity, entity_id, before JSON, after JSON, reason, ip, user_agent, ts.
  Super admin page: search/filter by actor, entity, date; CSV export.
- Maker-checker: `approval_requests` table + UI inbox. Required for fee rule changes, refunds, payouts,
  credit notes, money flags. The maker can't approve their own request. Requests expire after 72h.
- Impersonation: "View as merchant" is read-only, needs a reason, shows a red banner and is logged. Break-glass write access
  needs super_owner approval and expires after 30 minutes.

Merchant panel:
- Team & roles page: polish the existing one: invite, role, remove, last login. Add optional 2FA for merchant users.

Tests: permission matrix test, 2FA flow, maker≠checker, audit row created for each action.
Browser verification: log in as each staff role and confirm what each can and can't see; propose and approve a fee change
using two different staff accounts; check that the audit log shows before and after values.
Exit test: no staff member can move money alone, and every action can be traced.
PHASE 3 — Carrier contracts and margin (3–4 weeks)
text
Phase 3: Carrier contracts, cost vs sell, margin. This is QBox's core difference from OTO.

- `carriers`, `carrier_contracts` (versioned: version, valid_from/to, status draft|active|expired),
  `rate_cards` (zone × weight band → cost), surcharges (fuel %, COD fee, remote area, return), SLA targets.
- `sell_price_rules`: markup per carrier/zone/plan/merchant (percent or fixed), with priority order.
- Quote engine: carrier cost + markup = sell price; + 5 SAR platform fee. Refuse below-cost quotes (keep the existing guard),
  log every refused quote.
- Every shipment stores snapshot: contract_version, cost, sell, markup, fee, margin (never recompute history).
- Super admin screens: contracts list/detail with diff between versions; rate card upload (CSV/XLSX) with
  validation preview; margin report (by carrier, zone, merchant, day); low-margin alerts;
  rate-change simulator ("if the new card had applied last month, the margin would be X"); scheduled activation.
- Carrier scorecards: on-time %, failed delivery %, damage %, avg pickup time; auto-disable or fallback rule
  when a threshold is breached (behind a flag, needs approval).
- Carrier invoice import: upload carrier invoice → line-by-line match to shipments → mismatches queue
  (overcharged, unknown AWB, weight dispute) → dispute status.

Merchant panel:
- Rate calculator / checkout: show carriers with price, ETA, and the 5 SAR fee as a separate line. Never show carrier cost or margin.

Tests: quote engine table-driven tests (zones × weights × surcharges), version snapshot, invoice matching.
Browser verification: upload a test rate card, simulate, activate in staging; quote as the test merchant and check
that the price matches the formula; import a sample carrier invoice and see the mismatches listed.
Exit test: a monthly carrier invoice reconciles to our shipments, with the differences listed.
PHASE 5 — Finance, COD and invoicing (4 weeks)
text
Phase 5: COD balances, settlements, invoices, ZATCA. No wallets: merchants pay per shipment at checkout.

- Per-shipment payments: payment record per shipment (gateway ref, amount, VAT, status), refunds back to the
  same card (maker-checker), and failed/abandoned payment handling. No label is created until payment succeeds.
- COD ledger by stage: expected → collected_by_carrier → remitted_to_qbox → available_in_merchant_balance
  → settled_to_merchant, with ageing.
- Merchant COD balance = remitted COD not yet settled (pending vs available shown separately).
- Settlements (super admin): create settlement for one or many merchants (select available COD lines) → approve
  (maker-checker) → bank file export (confirm the bank format with me) → mark paid with a bank reference → statement PDF.
  No automatic deduction of fees; manual adjustments only, with a reason and approval. Settlement schedule
  per merchant (weekly / twice-weekly / on request) as a setting. The IBAN must be KYB-verified; an IBAN change
  holds settlements for 48h and is audited.
- Three-way reconciliation: carrier remittance file vs payment gateway settlement vs ledger; difference queue.
- Merchant invoices: monthly = subscription + shipment fees (+ add-ons), 15% VAT, credit notes,
  ZATCA submission queue (reuse the existing module) with status/retry, PDF in Arabic + English.
- Dunning: past-due reminders on day 1, 7 and 14 → restrict new shipments (behind a flag) → suspend, each step audited.
- Reports: AR ageing, VAT report, margin by carrier and merchant, COD float, accounting export (CSV/Xero/QuickBooks format, ask me which).

Merchant panel:
- COD page: balance (pending / available), per-shipment COD status, next settlement date,
  settlement history with downloadable statements.
- Invoices page: per-shipment tax invoices + monthly subscription invoices, PDF download, ZATCA QR.

Tests: payout calc, netting, VAT rounding, credit note reversal, ZATCA XML validation against the sandbox.
Browser verification: run a payout in staging end to end with two staff accounts; download an invoice PDF
and check VAT and the QR code; check that the merchant panel COD page matches the super admin.
Exit test: a month-end close with zero unexplained differences.
PHASE 2 — Merchant 360, plans and entitlements (2–3 weeks)
text
Phase 2: Merchant 360 and the plan/module engine (like OTO).

- Catalog: plans (Free/Starter/Scale/Pro), modules (discounted rates, sales channels, warehouses, SLA mgmt,
  WhatsApp/email notifications, customer service, branch mgmt, click & collect, order mgmt, lockers, API),
  add-ons, limits (users, stores, free shipments, lockers, API calls). Versioned plan prices.
- Entitlement service: `can(merchant, feature)` and `limit(merchant, key)` used by BOTH panels and the API.
  Cache it, and clear the cache on change.
- Per-merchant overrides: fee, limits, trial extension — each needs a reason and an end date, expires automatically, and is audited.
- Lifecycle state machine: applied → kyb_review → approved → trial → active → past_due → restricted
  → suspended → churned (with allowed transitions only); timeline on merchant page.
- KYB queue: documents (CR, VAT cert, IBAN letter), approve/reject with reason, re-request docs.
- Merchant 360 page: profile, KYB, stores/channels, plan & entitlements, wallet, invoices, shipments, lockers,
  tickets, risk score, internal notes (staff-only), timeline of all events.

Merchant panel:
- Plans page: compare plans, see the current plan and usage vs limits, upgrade/downgrade (proration), locked modules
  show an upgrade prompt instead of an error.
- Onboarding checklist: verify business → connect channel → add pickup address → first shipment → locker.

Tests: entitlement matrix, override expiry, illegal lifecycle transitions rejected, proration math.
Browser verification: downgrade the test merchant in staging and check that locked modules show the upgrade prompt;
add an override and check that the merchant panel reflects it within 1 minute.
Exit test: support can answer "why was this merchant charged this?" from Merchant 360 alone.
PHASE 4 — Shipment operations desk (3 weeks)
text
Phase 4: Ops desk.

- Global search (one box): AWB, order no., phone, merchant, locker ID, compartment code.
- Exception queues with SLA timers and owners: booking failed, no carrier pickup >24h, stuck in transit >N days,
  lost, damaged, failed delivery, return pending, locker parcel expired, COD not remitted.
- Actions (audited, permission-checked): retry booking, rebook with another carrier (shows the cost difference),
  cancel, correct status (with reason), refund the fee (maker-checker), contact the customer (template).
- Claims workflow: open → evidence → carrier claim filed → approved/rejected → credit to merchant (ledger).
- Saved views, bulk actions (with preview + confirm), CSV export.

Merchant panel:
- Shipment detail: full tracking timeline, proof of delivery, open claim/return button, support chat link.
- Bulk shipment upload (CSV) with a validation preview and per-row errors.

Tests: queue rules, rebook cost diff, claim → ledger credit.
Browser verification: create stuck test shipments in staging; clear one end to end in under 2 minutes; check the audit trail.
Exit test: support clears a stuck shipment in under 2 minutes, with a visible trail.
PHASE 6 — Locker fleet console (3–4 weeks)
text
Phase 6: Smart-locker fleet (QBox's hardware advantage).

- Fleet map + list: status (online/offline/degraded), last heartbeat, firmware, temperature, power, tamper,
  compartment occupancy, assigned merchant/site.
- Locker detail: compartments grid (free/occupied/faulty/reserved), parcel in each, access log, events.
- Remote actions (MQTT, needs a reason, audited, hardware_engineer role only): open compartment, reboot, lock/unlock,
  maintenance mode. Show the device acknowledgement or a timeout.
- Firmware rollout: upload a build → canary 5% → waves → auto-pause on error rate → rollback.
- Parcel lifecycle: deposit → notified → collected | expired → return; collection code resend; abandoned parcel queue.
- Alerts: offline > 10 min, tamper, temperature out of range → automatic maintenance ticket + notification.
- Installation pipeline (link to the factory panel): ordered → built → QA → shipped → installed → live.
- Reports: uptime per locker vs SLA, utilisation %, revenue per locker.

Merchant panel ("My QBox"):
- My lockers: status, occupancy, parcels waiting, expired parcels, request maintenance, usage stats.

Tests: use a simulated locker (an MQTT simulator script) in staging. NEVER send remote commands to production lockers
during tests unless I name a specific test unit.
Browser verification: stop the simulator → alert + ticket appear; open a compartment on the simulator → ack shown.
Exit test: an offline locker raises an alert and a ticket before a merchant complains.
PHASE 7 — Command center, risk, analytics (3 weeks)
text
Phase 7: Owner command center.

- Executive dashboard (Asia/Riyadh day boundaries): GMV, shipments, platform fee revenue (5 SAR × count),
  subscription MRR, carrier cost, gross margin, COD float, active merchants, new/churned, locker uptime.
  Every KPI has a tooltip definition and links through to the underlying rows. Every figure is read from the ledger.
- "Needs attention" queue across all modules: owner, age, severity.
- Risk: COD exposure limit per merchant, velocity rules (sudden volume spike, high RTO %), restrict on unpaid fees,
  fraud flags; risk score shown on Merchant 360.
- Analytics: cohorts, churn, ARPU, LTV, carrier mix, forecast; scheduled daily/weekly email report.
Browser verification: the dashboard numbers match the reconciliation page and the Phase 0 ledger totals.
Exit test: the owner can run the business from one screen each morning.
PHASE 8 — Platform operations (parallel, 2–3 weeks)
text
Phase 8: Platform ops.
- Feature-flag console: global / per-plan / per-merchant targeting, scheduling, approval for money flags, history.
- Notification templates (AR/EN; WhatsApp/email/SMS) with preview + test send to an allow-list only.
- Reason-code lists, merchant announcements (banner in the merchant panel).
- Integration monitor: webhooks in/out, carrier API errors, sales channels (Salla, Zid, Shopify), MQTT;
  retry + dead-letter queue views.
- Support inbox/tickets linked to merchant + shipment.
- PDPL: data export and deletion requests workflow with SLA and audit.
- Observability: error tracking (Sentry or similar), uptime checks for both domains + API, alerts for failed payments,
  carrier error spikes, offline lockers, disk > 80%, SSL < 14 days.
5. Manual VPS deploy runbook (agent follows this every time)
text
Pre-deploy (local/CI, never on the VPS):
1. All tests are green; build artifacts are built locally/CI.
2. git tag release-YYYYMMDD-HHMM; CHANGELOG updated.
3. Write down the commit list, the migrations (up + down), any new env vars and the rollback steps in docs/deploys/<tag>.md.
4. Development phase: go ahead without waiting. (After go-live, wait for my "deploy".)

Deploy (ssh root@69.62.125.223, key-based auth):
5. Check disk/CPU/RAM; abort if disk > 85% or load is high.
6. Back up the DB: dump to /var/backups/qbox/db-<tag>.sql.gz; check that the size is > 0 and the file lists tables.
7. Back up the current release directory (or keep the previous release symlink).
8. Upload the artifact (rsync/scp) to /var/www/qbox/releases/<tag>/; link the shared .env.
9. Run migrations.
10. Switch the `current` symlink; reload the app (pm2 reload / systemctl reload) with zero downtime; nginx -t && reload if changed.
11. Health checks: curl the /health endpoints for the API, merchant and super-admin → 200; tail the logs for 2 minutes with no new errors.

Rollback (if any check fails):
12. Point the symlink back to the previous release, reload, run the migration down if needed, and restore the DB backup only if data was corrupted.
13. Report what failed.

Security hardening (do once, in Phase 1, with my approval):
- Create a non-root `deploy` user with sudo limited to reload commands; SSH key only; disable password login;
  later disable root SSH login. Firewall: allow 22 (ideally restricted IPs), 80, 443, and the MQTT TLS port only.
- Daily automated DB backups off-server, with a monthly test restore.
6. Browser verification protocol (after every deploy)

Use a real browser. Take a screenshot of every step and save it to docs/phases/<phase>/screens/.

Global checks, both domains

[ ] Valid SSL, no mixed content, no console errors, no failed network calls (4xx/5xx)
[ ] Login, logout, 2FA, session expiry and the "no permission" page all work
[ ] Arabic RTL and English layouts both look correct; mobile width (390px) for the merchant panel
[ ] Every page loads in under 2 s; tables paginate; exports download
[ ] Empty, loading and error states render (not blank screens)

Merchant panel (test merchant only)

[ ] Dashboard numbers equal the sum of the shipment list and billing
[ ] Create a test shipment in carrier sandbox/test mode → the price breakdown shows the 5 SAR fee line → the label is generated
[ ] Shipment detail timeline, invoices PDF, COD page, plans page, team page, My QBox

Super admin

[ ] The test shipment appears with cost, sell, fee and margin; the ledger rows match
[ ] The action you just tested appears in the audit log with before/after values
[ ] Reconciliation page shows 0 difference
[ ] Role-restricted pages are blocked for the analyst_readonly role

Production rule: on production, checks are read-only except on the test merchant. No real carrier bookings, payouts, refunds or locker commands.

7. Merchant panel improvements (spread across phases)
Area	Improvement	Phase
Billing	Ledger-based charges, 5 SAR line visible, transaction export	0
Team	Roles polish, optional 2FA, last login	1
Plans	Plan compare, usage vs limits, upgrade prompts on locked modules	2
Onboarding	Step checklist to the first shipment	2
Checkout	Carrier comparison: price, ETA, fee line	3
Shipments	Timeline, POD, claims/returns, bulk CSV upload	4
COD & invoices	Payout status, statements, ZATCA PDFs	5
My QBox	Locker status, occupancy, expired parcels, maintenance requests	6
Global	AR/EN, RTL, mobile, notifications centre, announcements	8
8. Order and timeline

R → 0 → 1 → 3 → 5 → 2 → 4 → 6 → 7, with 8 running in parallel. These phases protect revenue first, then daily operations, then the hardware, then analytics. Estimate: about 5–6 months with one team, about 3–4 months with two.

9. Decisions

Decided

Revenue: subscription + flat 5 SAR per shipment (configurable fee rule).
Carriers: QBox's own contracts; merchants never see carrier cost.
Payment: no wallets; the merchant pays for each shipment at checkout through the gateway.
Plans do not include free shipments; the 5 SAR fee is always charged.
COD: QBox collects and holds COD; merchants have a COD balance; super admin settles it to the merchant's IBAN.
No automatic fee deduction from COD.
Environment: development on production (owner decision 2026-11-16): deploy directly to the VPS with a backup first and verify there with test accounts. Staging is optional.

Still open (agent asks when it reaches the relevant phase):

Which payment gateway (Moyasar, HyperPay, Tap, …), and does it support saved cards for subscriptions?
The bank file format for settlements, and the default settlement schedule.
Accounting export format.