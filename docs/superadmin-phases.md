# QBox super admin: phased delivery plan, synced with the merchant panel

Written 2026-11-17. This replaces the phase list in [superadmin-roadmap.md](superadmin-roadmap.md) (that file keeps the principles, the industry-level checklist and the metrics). Module numbers (M1 to M18) are from [superadmin-module-plan.md](superadmin-module-plan.md).
Estimates are planning numbers for one engineer working with Claude, hand deploys, no CI deploys; re-estimate at the start of each phase.

## 1. How the two panels stay in sync (rules for every phase)
1. **One source of truth.** Super admin never keeps its own copy of merchant data. It reads and writes the same tables through the same services the merchant panel uses.
2. **Configuration flows down.** Plans, fees, carrier availability, templates, reasons and flags are set in super admin and read by the merchant panel from versioned config and entitlement endpoints. The merchant panel never hard-codes them.
3. **Events flow up.** Merchant actions write domain events (outbox). Super admin consumes them into queues, cases, counters and alerts.
4. **Every staff action that touches a merchant is visible to them,** in plain words, in the merchant's Activity and (where it matters) by notification.
5. **Contracts first.** Each module adds a contract file under `contracts/` (API shape, events, statuses) before code; changing it needs both panels updated in the same release.
6. **Flags on both sides.** `<module>.enabled` for staff screens and a merchant-side flag for each new merchant behaviour, default OFF, rolled out to a pilot list first.
7. **Each phase ends with a cross-panel scenario:** do something in one panel, see the right result in the other (with "View as merchant" and the test accounts). The phase is not done until that scenario passes on production.

## 2. Phase overview
| Phase | Name | About | Modules finished in this phase |
|---|---|---|---|
| 1 | Foundations and visibility | 4 weeks | M16 Platform operations, M1 Control tower, plus the shared admin kit, cases engine, my queue, Ctrl K search and reporting layer |
| 2 | Merchant lifecycle | 3 weeks | M2 Merchants (finish), M3 KYB and onboarding desk, M17 Access and security (finish) |
| 3 | Shipment operations and support | 4 weeks | M4 Shipment operations, M5 Claims, disputes and support desk |
| 4 | QBox fleet and field | 4 weeks | M10 QBox fleet, M11 Field and hardware operations |
| 5 | Carriers and pricing | 4 weeks | M6 Carriers and contracts, M7 Pricing and margin |
| 6 | Money and plans | 5 weeks | M8 Finance (gaps), M9 Plans and entitlements |
| 7 | Connect and communicate | 5 weeks | M12 Integrations and developers, M13 Notifications and content, M15 Risk and trust |
| 8 | Insight and growth | 4 weeks | M14 Reports and analytics, M18 Growth, final hardening |

Total about 33 weeks. Every module M1 to M18 appears exactly once. Foundations are built in Phase 1 and reused after.

## 3. Phase detail

### Phase 1: Foundations and visibility (modules M16, M1)
**Super admin builds**
- Admin kit (standard list with filters, saved views, export, bulk select; detail template; attention panel; timeline; notes), taken from the merchants module.
- Cases engine (type, status, priority, assignee, deadline, links, attachments, comments), my queue, staff notifications.
- Ctrl K search (merchants, shipments by reference or AWB, orders, devices, staff).
- Reporting layer: hourly and nightly aggregates, async CSV exports.
- M16 Platform operations: jobs and queues, outbox, system / integration / notification logs, health checks, alert rules to the owner, settings and flags screen.
- M1 Control tower: GMV, shipments, revenue (live only), exceptions by problem group, carrier and device health, money at risk, today's work.

**Merchant panel sync**
- Shared status and reason vocabulary registered in one place; merchant panel reads it.
- Maintenance banner and degraded-mode notice driven from platform operations.
- Merchant home "Shipments need action" uses the same problem groups as the control tower.

**Exit scenario:** stop a queue worker on purpose; an alert reaches the owner and the control tower shows it; the merchant panel shows no errors.

### Phase 2: Merchant lifecycle (modules M2, M3, M17)
**Super admin builds**
- M2: merchant health score and churn risk, segments, account owner, bulk actions, merchant notes and timeline (done). Credit and risk limits do not apply (no wallets); per-merchant fee, module and flag overrides move to Phases 5 and 6 where they are enforced (see the Phase 2 report).
- M3 KYB desk: review queue with deadline, assign, document viewer, request correction, approve and reject with reason, expiry re-verification, installation request creation (exists in onboarding).
- M17: IP allowlist views, break-glass review, session management, key rotation checklist.

**Merchant panel sync**
- KYB status, correction requests and expiring-document warnings shown to the merchant, with upload to answer.
- Suspended, restricted and pending states render consistently (restricted-access page, banners).
- Merchant sees "who changed what" in Activity for staff actions on their account.

**Exit scenario:** merchant uploads a document; it lands in the KYB queue; staff requests a correction; merchant sees it and re-uploads; staff approves; merchant gets the email and the panel unlocks.

### Phase 3: Shipment operations and support (modules M4, M5)
**Super admin builds**
- M4: global shipment explorer, exceptions queue (failed booking, stuck, delayed pickup, lost, COD mismatch) with owner and deadline, bulk cancel / reprint / re-book, manual status override with reason, tracking timeline, carrier call log.
- M5: claims and tickets on the cases engine (lost, damaged, weight dispute, COD mismatch, general), carrier escalation, merchant replies, canned messages, deadlines, links to shipment and ledger, refund proposal (maker-checker).

**Merchant panel sync**
- Merchant Customer Service page becomes the front door of the same tickets: create, reply, attach, see status and deadline.
- Merchant shipment page shows exception state and the action staff took.
- Returns and claims status visible to the merchant; refunds appear in their payments.

**Exit scenario:** merchant opens a lost-parcel claim; it appears in staff queue with a deadline; staff escalates to the carrier and replies; merchant sees the reply and the outcome; a refund goes through approval and shows in the merchant's payments.

### Phase 4: QBox fleet and field (modules M10, M11)
**Super admin builds**
- M10: fleet map and list, online / offline, signal, last seen, alerts, door and tamper and camera events, compartment utilisation, uptime per device and site, remote commands, staged firmware rollout with stop and rollback.
- M11: sites and locations, installation scheduling, technician assignment, spare parts and inventory, maintenance cases, RMA with the Factory panel, courier and driver management for locker drop-off and pickup, custody chain view.

**Merchant panel sync**
- Merchant Devices and Lockers pages read the same health, utilisation and event data; maintenance notices and planned downtime appear to the merchant.
- Installation request status (requested, scheduled, installed) updates in the merchant panel and the Factory panel from the same record.
- Merchant sees which of their parcels are in which compartment and the custody history.

**Exit scenario:** unplug a test locker; an alert and a maintenance case appear in staff queue; the merchant sees the device as offline with a notice; after repair the case closes and the merchant view recovers. Roll a firmware version to one test locker, then stop it.

### Phase 5: Carriers and pricing (modules M6, M7)
**Super admin builds**
- M6: carriers, accounts, contracts and rate cards, service and status / city mappings, booking-failure rate, SLA scorecards (on-time, first attempt, damage), kill-switch per carrier, carrier invoice vs our cost reconciliation.
- M7: margin per carrier, merchant and lane, price simulator, customer-specific price lists, promotions with limits, versioned fee rules, approvals for price changes.

**Merchant panel sync**
- Price calculator and checkout quote read the live rate cards and rules; a carrier kill-switch removes the carrier from quotes immediately and shows a notice.
- Merchant-specific price lists and promotions apply at quote time and are explained on the quote line (shipping, platform fee, VAT).
- Carrier accounts page shows only what the merchant is allowed to see (never carrier cost or margin).

**Exit scenario:** change a markup rule through approval; the merchant quote changes accordingly; disable a carrier; it disappears from the merchant quote within a minute; the margin report shows the effect.

### Phase 6: Money and plans (modules M8, M9)
**Super admin builds**
- M8 gaps: ledger explorer (read only, drill to source), dunning and collections, credit notes, month-end close checklist, tax and financial reports, COD aging.
- M9: plan and module builder, add-ons, trials, coupons, usage billing, per-merchant entitlement overrides, entitlement checks enforced on the server.

**Merchant panel sync**
- Navigation, pages and API limits in the merchant panel are driven by the merchant's entitlements; locked modules show an upgrade state, not an error.
- Subscription, billing, wallet, COD and payouts pages show the same figures as the ledger explorer.
- Dunning notices, credit notes and invoices reach the merchant.

**Exit scenario:** create a plan with one module off; assign it to a test merchant; the module disappears from their panel and API; upgrade the plan; it returns; invoice, credit note and ledger entries agree.

### Phase 7: Connect and communicate (modules M12, M13, M15)
**Super admin builds**
- M12: sales-channel app health (Salla, Zid, Shopify, WooCommerce and others), webhook delivery log with replay, API keys and rate limits, partner status.
- M13: templates per event and channel (SMS, email, push, WhatsApp) in Arabic and English with preview and test send to the allow-list, provider settings, delivery logs, merchant announcements, catalogues of reasons and statuses.
- M15: fraud and abuse rules, blocked lists, address risk, velocity limits, suspicious-payment review, PDPL requests (access, erasure) as cases with deadlines, retention rules.

**Merchant panel sync**
- Merchant Sales Channels, Webhooks and API Integrations pages show the same health and logs, with a replay button for their own failed deliveries.
- Every merchant and customer message uses the managed templates; merchant notification settings choose among them.
- Merchant sees announcements; PDPL and blocked-list effects appear in their order and customer screens.

**Exit scenario:** break a test webhook; it shows in staff logs and the merchant's log; replay it; edit a template in super admin and see the new wording in a test message to the allow-list.

### Phase 8: Insight and growth (modules M14, M18)
**Super admin builds**
- M14: operational and financial dashboards, cohorts, scheduled reports, exports, embedded BI for ad-hoc questions.
- M18: leads and sales pipeline, referral and affiliate (commissions), partner and reseller management, campaigns, data center (imports and exports history), public status page (hosted).
- Final hardening: load check, index review, accessibility pass, Arabic and phone-width pass for every module, runbooks, backup and restore drill.

**Merchant panel sync**
- Merchant Analysis and Reports use the same reporting layer so their numbers match staff numbers.
- Referral codes and campaign offers work in merchant sign-up and checkout.

**Exit scenario:** a merchant's report total equals the same figure in super admin for the same period; a referral earns a commission that appears in finance.

## 4. Definition of "complete" for the whole super admin
- All 18 modules shipped, each passing the 12-point checklist in the roadmap.
- Every merchant-facing setting has a global default, a per-merchant override and an oversight view in super admin.
- Every phase exit scenario passes on production with test accounts; screenshots stored under `docs/phases/<n>/screens/`.
- Runbook, changelog and permissions matrix updated per module.

## 5. Dependencies and order logic
- Phase 1 first: the kit, cases engine, search and reporting layer are used by every later phase.
- Phase 2 before 3: staff need the merchant lifecycle and cases working before support and claims.
- Phase 4 is independent of 3 and 5 and can swap with Phase 5 if the carrier-contract answer is "yes, we hold contracts" (then run Phase 5 first).
- Phase 6 needs Phase 5 (margin) and Phase 3 (refunds, credit notes).
- Phase 7 needs Phase 1 (logs) and Phase 6 (entitlements for API access).
- Phase 8 needs the reporting layer from Phase 1 and data from all earlier phases.

## 6. Decisions that can move modules
1. Carrier contracts held by QBox: Phase 5 goes before Phase 4.
2. Support run by carrier, not QBox: shrink M5 to claims tracking and merchant messaging.
3. QBox fleet sold to merchants rather than owned: add warranty and ownership transfer to M11.
