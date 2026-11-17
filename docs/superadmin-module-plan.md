# Super admin: what it needs to be a full control tower (2026-11-17)

Inputs: a read-only walk of the OTO merchant dashboard (signed in as our own OTO account, nothing changed); the earlier OTO audit in `docs/oto-reference/` (110 parity rows); our merchant panel navigation (`features/shell/navigation.tsx`); our super admin navigation (`views/Sidebar/index.tsx`); the backend app list; two web searches (links at the end).

## 1. What OTO shows a merchant, and why each part needs a super admin counterpart

OTO Main menu: Home (shipments that need action, 8 status counters) · Shipping (Shipments, Returns, Price Calculator, marketplace, Customer Service) · Integrations (Sales Channels, Shipping Partners) · Performance (Dashboard, Analysis, Reports).
OTO Settings menu: Account (Profile, Company, Brands, Notifications) · Payments (COD Wallet) · Management (Warehouses, Users, Products, Boxes, Printing Templates) · Return Settings (Return Portal) · Data Center (Uploads, Downloads) · Advanced (Reason Settings, Shipping Automation) · Developers (API Integrations, API Documentation, Webhooks) · Logs (System, Integration, Notification). Plus a plan card ("OTO Modules", tiered, toggles per module) and a Communication Center (notifications, announcements, order comments).

Every one of those merchant screens is something a platform operator must be able to (a) set a global default for, (b) override per merchant, and (c) watch across all merchants. OTO's own admin is not public, so the super admin list below is derived from that rule plus industry norms, not copied.

## 2. What we have today

Super admin: Dashboard, Merchants (360 page, 14 views), Shipping (Carriers, Queues, Markup rules, COD reconciliation, Prepaid shipments, Shipping controls, shipments explorer), QBoxes (device list), Billing and finance (Subscriptions, Pricing and tiers, Revenue, Revenue reconciliation, Money flags, Refund requests, Prices, Moyasar settlements, Reconciliation), ZATCA (5 pages), Email log, Staffs, Approvals, Staff access, Roles and permissions, Audit log, My security. Separate Factory panel for hardware and installations.
Merchant panel is much wider (stores, orders, products, coupons, customers, shipments, packaging, warehouses, returns, analysis, reports, sync health, carrier accounts, wallet, COD, billing, subscription, payouts, automation, printing, notices, devices, lockers, support).
Backend apps that have no super admin screen yet: customers, notifications, promotion, commissions, payouts, observability, cameras, mqtt, technicians, sites, locations, driver, deliveries, packing, warehouses, brands, merchant_api, verification.

## 3. Target modules (status today, priority)

P0 = needed to run the business safely; P1 = needed to scale; P2 = growth.

| # | Module | What it must do | Today | Pri |
|---|---|---|---|---|
| 1 | Control tower (home) | Live GMV, shipments, revenue, SLA breaches, exceptions by problem group (like OTO's "need action"), carrier and device health, money at risk, today's queue per role | Basic dashboard | P0 |
| 2 | Merchants and accounts | 360 page (done); health score and churn risk; segments; account owner; credit and risk limits; per-merchant overrides (fees, modules, flags); bulk actions | Strong base | P1 |
| 3 | KYB and onboarding desk | Review queue with SLA, assign reviewer, document viewer, request-correction, approve, re-verification on expiry | Backend only; page removed | P0 |
| 4 | Shipment operations | Global explorer, exceptions queue (failed booking, stuck, delayed pickup, lost), bulk cancel/reprint/re-book, manual status override with reason and audit, tracking timeline | Explorer + queues (partial) | P0 |
| 5 | Claims, disputes and support desk | Tickets, lost/damaged/weight-dispute claims, carrier escalation, SLA timers, canned replies, links to shipment and merchant, merchant communications | Missing | P0 |
| 6 | Carriers and contracts | Carrier and account setup, contracts and rate cards, service and status/city mappings, booking-failure rate, SLA scorecards, carrier invoice vs our cost reconciliation, kill-switch per carrier | Carriers, mappings partly | P1 |
| 7 | Pricing and margin | Rate cards, markup rules (done), versioned platform fee (done), customer-specific price lists, promotions, margin per carrier/merchant/lane, price simulator | Partial | P1 |
| 8 | Finance | Payments, refunds, COD settlement (maker-checker), ledger explorer, invoices and credit notes, VAT, ZATCA, payouts, dunning and collections, month-end close, financial reports | Mostly built | P1 (gaps: ledger explorer, dunning, close) |
| 9 | Plans and entitlements | Plan and module builder (OTO's "modules" idea): which features each plan has, add-ons, trials, coupons, usage billing, per-merchant entitlement overrides | Subscriptions + tiers | P1 |
| 10 | QBox fleet | Registry, health and telemetry, remote commands, firmware rollout (OTA), compartment utilisation and occupancy, door and camera events, offline alerts, maintenance tickets, site and location management | Device list only | P0 |
| 11 | Field and hardware operations | Installation scheduling, technicians, spare parts and inventory, production batches, RMA; courier/driver management for locker drop-off and pickup, custody chain | Factory panel + backend | P1 |
| 12 | Integrations and developers | Sales-channel app health (Salla, Zid, Shopify...), webhook delivery log and replay, API keys and rate limits, partner status | Missing in super admin | P1 |
| 13 | Notifications and content | Templates per event (SMS, email, push, WhatsApp) in AR/EN, provider config, delivery logs, announcements to merchants, status and reason catalogues | Email log only | P1 |
| 14 | Reports and analytics | Operational and financial dashboards, cohorts, scheduled reports, exports, custom report builder | Revenue only | P1 |
| 15 | Risk and trust | Fraud and abuse rules, blocked lists, address risk, velocity limits, suspicious payments, PDPL requests (access, erasure), retention | Missing | P1 |
| 16 | Platform operations | Settings and feature-flag UI, jobs and queues, outbox, system/integration/notification logs, health and alerting, maintenance mode, status page | Settings registry, partial | P0 (logs, jobs, alerts) |
| 17 | Access and security | Roles, approvals, audit, sessions (done); IP allowlist, break-glass, secret rotation views | Done (Phase 1) | P2 |
| 18 | Growth | Leads and sales pipeline, referral and affiliate (commissions), partner and reseller management, campaigns | Missing | P2 |

## 4. Suggested build order

1. **Operate safely (P0):** control tower, shipment exceptions, claims and support desk, QBox fleet monitoring, platform operations (logs, jobs, alerts), KYB desk.
2. **Protect margin (P1):** carrier scorecards and invoice reconciliation, margin analytics, plans and entitlements, ledger explorer and dunning.
3. **Scale (P1):** integrations monitoring, notification templates, reports builder, risk and PDPL tooling, field and hardware operations.
4. **Grow (P2):** CRM and partners.

Each module ships the way the merchants module did: backend endpoints with audit and flags, server-side tables with filters and export, tests, hand deploy, browser check.

## 5. Questions that change the plan
- Do we hold carrier contracts ourselves (we buy at cost, sell at price)? Then carrier invoice reconciliation and margin analytics move up.
- Who runs support: our staff or the carrier? Decides whether the claims desk is P0.
- Is the QBox fleet owned by us or sold to merchants? Decides firmware, maintenance and RMA scope.

## Sources
- [Parcel Pending](https://www.parcelpending.com/en-us/) and [Smart Locker IoT module](https://advisoryapps.com/modules/smart-locker-iot): remote monitoring, usage and maintenance analytics, role-based access.
- [Shipmozo: enterprise shipping software](https://www.shipmozo.com/blog/enterprise-shipping-software-shipmozo-large-enterprise), [ClickPost: carrier integration platform](https://www.clickpost.ai/blog/carrier-integration-platform), [eGrow: multiple delivery companies](https://www.egrow.com/en/blog/manage-multiple-delivery-companies-one-dashboard-2026): control-tower exception view, COD reconciliation, weight-dispute claims, carrier allocation by performance (vendor claims, not independent).
