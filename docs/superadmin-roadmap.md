# QBox super admin: roadmap to a full industry-level control tower

Written 2026-11-17. Builds on [superadmin-module-plan.md](superadmin-module-plan.md) (the 18 modules and why). This document says **in what order, with what foundations, and how we know each part is industry level**.
Estimates assume one engineer working with Claude, hand deploys to the VPS, no CI deploys (owner decision), and test accounts only. They are planning numbers, not promises; re-estimate at the start of each phase.

## 0. The goal in one sentence
Staff can see everything that happens on the platform (merchants, shipments, money, QBoxes, carriers, integrations), act on it from one place with the right permissions, and every action is audited, reversible where possible, and measurable.

## 1. Principles
1. **Operate before optimise.** First the screens that stop money leaks and customer pain (exceptions, claims, fleet, logs), then analytics and growth.
2. **Build the engine once.** Cases, queues, SLAs, timelines, notes, attachments and bulk actions are shared by KYB, claims, support, exceptions and maintenance.
3. **Every module ships behind a flag (default OFF), with audit, RBAC per action, maker-checker for money, tests, a runbook, and a browser check on production.**
4. **Buy what is not our differentiator** (error tracking, hosted status page, ad-hoc BI); build what is (shipments, carriers, money, QBox fleet, cases).
5. **Production is development** (owner rule): backup first, deploy by hand, verify in the browser, roll back on failure.

## 2. Foundations (Phase A: do first, they speed up every later phase)
| # | Foundation | What it is | Why first |
|---|---|---|---|
| A1 | **Admin kit** | Extract from the merchants module: standard list (server paging, filters bar with date-range and chips, saved views, column chooser, bulk select, CSV export), detail page template (header facts, grouped tabs, deep links), attention panel, timeline, notes | Every new module becomes days, not weeks, and looks the same |
| A2 | **Cases engine** | One model for work items: type, status, priority, assignee, SLA due, links (merchant, shipment, device, order), attachments, comments, history | KYB desk, claims, support, exceptions, maintenance all reuse it |
| A3 | **My queue + staff notifications** | Per-person inbox: assigned cases, SLA warnings, approvals waiting, alerts | Staff work from one place; SLAs become visible |
| A4 | **Global search (Ctrl K)** | One box: merchants, shipments (reference, AWB), orders, devices, tickets, staff; grouped results with deep actions | The fastest way to operate; OTO has it |
| A5 | **Reporting layer** | Nightly and hourly aggregate tables (shipments, revenue, carrier, device) so dashboards never run heavy queries on live tables; async CSV exports | Dashboards stay fast at 100x data |
| A6 | **Platform ops basics** | Jobs and queues view (Celery, outbox), system / integration / notification logs, error tracking, alert rules to the owner | You cannot run what you cannot see |
| A7 | **Permissions per module** | Matrix rows and approval rules for every new module added with the module | Keeps Phase 1 security intact |

**Exit:** a new list or detail page can be built from the kit in under a day; a case can be created, assigned, timed and closed; Ctrl K finds a shipment by AWB; an alert reaches the owner when a queue stalls.

## 3. Phases

### Phase 1 (about 3 to 4 weeks): See everything
- Foundations A1, A5, A6, A7.
- **Control tower home:** GMV, shipments, revenue (live only), SLA breaches, exceptions by problem group (failed booking, stuck in transit, delayed pickup, COD overdue), carrier health, device health, money at risk, today's work.
- **Platform operations:** jobs and queues, logs (system, integration, notification), health checks, alerts, flags and settings UI polish.
- **Exit:** the owner opens one page in the morning and knows what is wrong; an outage is noticed by an alert, not by a merchant.

### Phase 2 (about 4 weeks): Work the exceptions
- Foundations A2, A3, A4.
- **Shipment operations:** global explorer upgrade, exceptions queue with owner and SLA, bulk cancel / reprint / re-book, manual status override with reason, tracking timeline, carrier call log.
- **KYB and onboarding desk:** review queue, assign, document viewer, request correction, approve, expiry re-verification (the backend exists).
- **Claims, disputes and support desk:** lost / damaged / weight-dispute / COD-mismatch cases, carrier escalation, merchant replies, canned messages, SLA timers, links to shipment and ledger.
- **Exit:** no exception sits unowned; KYB turnaround and claim resolution time are measured.

### Phase 3 (about 4 weeks): Run the QBox fleet
- **Fleet monitoring:** map and list, online / offline, signal, last seen, alerts, door and tamper events, camera events, compartment utilisation and occupancy, uptime per device and site.
- **Remote operations:** commands (unlock, restart, config), firmware rollout (staged OTA with rollback), maintenance cases (A2) with parts used.
- **Sites and locations,** installation scheduling, technician assignment, spare-parts inventory, RMA flow with the Factory panel.
- **Exit:** a dead locker raises a case before the merchant calls; a firmware release goes to 10% then 100% with a stop button; utilisation per site is a report.

### Phase 4 (about 4 weeks): Protect margin
- **Carrier management:** contracts and rate cards, SLA scorecards (on-time, first-attempt, damage, booking-failure rate), kill-switch per carrier, status / city mapping inbox (exists), carrier invoice vs our cost reconciliation (needs the carrier-contract answer).
- **Pricing and margin:** margin per carrier / merchant / lane, price simulator ("what would this parcel cost"), customer-specific price lists, promotions with limits, versioned fee rules (exists), approval for price changes (maker-checker).
- **Exit:** every shipment's cost, price and margin is explainable; a carrier that degrades is spotted from the scorecard, not from complaints.

### Phase 5 (about 4 weeks): Monetise cleanly
- **Plans and entitlements:** plan and module builder (which features each plan has), add-ons, trials, coupons, usage billing, per-merchant overrides, entitlement checks enforced server side.
- **Finance gaps:** ledger explorer (read only, double-entry, drill to source), dunning and collections, credit notes, month-end close checklist, tax and financial reports.
- **Reports and analytics:** operational and financial dashboards, cohorts, scheduled reports, exports; embed a BI tool for ad-hoc questions instead of building a report designer.
- **Exit:** a plan change is a configuration, not a deploy; month-end close is a checklist the finance person completes.

### Phase 6 (about 5 weeks): Connect and protect
- **Integrations and developers:** sales-channel app health (Salla, Zid, Shopify, WooCommerce...), webhook delivery log with replay, API keys and rate limits, partner status page.
- **Notifications and content:** templates per event and channel (SMS, email, push, WhatsApp) in Arabic and English with preview and test-send to the allow-list, provider settings, delivery logs, merchant announcements, reason and status catalogues.
- **Risk and trust:** fraud and abuse rules, blocked lists, address risk, velocity limits, suspicious-payment review, PDPL requests (access, erasure), retention rules.
- **Exit:** a broken webhook is replayed in one click; a template changes without a deploy; a PDPL request is a tracked case with a deadline.

### Phase 7 (ongoing): Grow
- Leads and sales pipeline, referral and affiliate (commissions), partner and reseller management, campaigns, data center (imports and exports history), public status page (hosted).

## 4. What "industry level" means here: the checklist every module must pass
1. Lists: server-side paging, search, filters with chips, sort, saved views, column chooser, CSV export (audited), empty / loading / error states.
2. Detail: header facts, attention items, grouped tabs, deep links, timeline, notes.
3. Actions: reason required for risky ones, confirmation, bulk with preview, undo or reversing entry where possible.
4. Security: RBAC per action, approvals for money, PII masked in lists, full value only with permission and an audit row, sessions and 2FA enforced.
5. Audit: every staff action writes an event (actor, action, target, before, after, reason).
6. Money: integer halalas, immutable ledger entries, corrections are reversing entries, live and test never mixed.
7. Performance: p95 under 500 ms for list and detail; no query without an index; heavy numbers come from the reporting layer.
8. Reliability: flags default OFF, reversible migrations, backup before deploy, health-gated deploy with rollback.
9. UX: Arabic and English (RTL), Riyadh time, keyboard navigation, accessible contrast, works at tablet width.
10. Observability: errors tracked, alerts on failure, job and webhook visibility.
11. Quality: unit and integration tests, a production end-to-end spec with screenshots, runbook and changelog updated.
12. Measurable: each module has 2 or 3 outcome metrics (below).

## 5. Outcome metrics (how we know it works)
| Area | Metric | Target to aim for |
|---|---|---|
| Exceptions | Time from exception to owner assigned; to resolved | under 15 min; under 24 h |
| KYB | Submission to decision | under 1 business day |
| Claims | Open to resolved | under 5 working days |
| Fleet | Device uptime; time to detect offline | 99%+; under 5 min |
| Carriers | On-time rate and booking failure rate per carrier | tracked weekly; alerts on drop |
| Money | Unreconciled COD older than 14 days; margin leakage | zero; reported monthly |
| Platform | Staff-found-first incidents vs merchant-reported | 90% found by us first |

## 6. Build versus buy
| Need | Recommendation |
|---|---|
| Error tracking | Buy (Sentry or similar) |
| Public status page | Buy (hosted) |
| Ad-hoc analytics | Embed Metabase or Superset on the reporting tables |
| Metrics and alerts | Reuse existing Prometheus; add Grafana alert rules |
| Support desk | Build light cases on our engine (links to shipment and ledger are the value); keep the option to bridge to a chat tool |
| Everything about shipments, carriers, money, QBox | Build |

## 7. Risks and open decisions
- **Carrier contracts and invoices** (do we hold them?) decide whether Phase 4 reconciliation is needed or later.
- **Support ownership** (our staff or the carrier) decides the size of the claims desk.
- **QBox ownership** (ours or sold) decides firmware, maintenance and RMA depth.
- **One real super admin today:** approvals use solo mode; add a second finance approver before money modules go live.
- **Data volume:** dashboards on live tables will not scale; Phase 1 reporting layer is not optional.
- **Scope creep:** each phase has an exit test; we do not start the next until it passes.

## 8. How each phase is delivered
Backup the production database (verify not empty, keep 10) → build and test locally (one small test set, no CI) → deploy backend by hand (`deploy.sh`, health-gated) and panel by hand (`activate-release.sh`) → verify in the browser on super-admin.qbox.sa and run the module's end-to-end spec with the test super admin → update runbook and changelog → report what was and was not checked.
