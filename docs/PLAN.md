# QBox merchant panel (OTO-parity brief): plan

Written 2026-10-28 from the "senior full-stack engineer" brief (OTO-style merchant panel, Aramex, Salla, smart lockers).
This is a **gap plan**: most of the brief is already built locally (unpushed) in Qbox-Backend and Qbox-Frontend-Panels.
Milestones below cover only what is missing or what conflicts with the brief.

```text
Repository:  Qbox-Backend (Django/DRF) and Qbox-Frontend-Panels (Next.js static export + react-router, pnpm/turbo)
Ownership:   backend owns APIs, money, carriers, channels; panels own the merchant UI. Qbox-Hardware is not changed.
Reason:      merchant shipping panel with OTO-equivalent workflows
Contracts:   locker delivery reuses the existing device contracts (contracts/api/locker-device-v1.md, MQTT v1); no new contract
Interface:   /api/v1/merchant-shipping/*, /api/v1/integrations/*, new /api/v1/merchant-home/, /support/tickets/, /merchant-api-keys/
```

## 1. Repo audit (facts, not plans)

| Area | Stack and convention found |
|---|---|
| Backend | Django + DRF, PostgreSQL, Redis + Celery (beat), drf-spectacular (OpenAPI), DRF throttles, ruff, `manage.py test` (Django test runner), `scripts/quality_gate.sh`, standards ratchets (`scripts/standards/run.sh`: 300-line files, C901 baseline, import-linter, endpoint snapshot) |
| Panels | `apps/merchant-panel` (React + react-router inside Next.js static export), TypeScript strict, Vitest + Testing Library, Playwright screenshot specs, i18n in `src/locales` (en/ar, RTL), light/dark, `scripts/check-no-fixtures.mjs` |
| Auth / tenancy | `accounts.Account` + `accounts.Merchant` + `AccountMember` with capabilities (`view`, `send`, `billing`, ...); `merchants/access_scope.py` classifies every URL; every merchant query is scoped to the caller's merchant |
| Feature flags | platform settings (`shipping.*`, `carriers.*`), all new money paths default OFF |
| Docs that already describe this domain | `Qbox-Backend/docs/shipping/{design,progress,carrier-sandbox-checklist}.md`, `docs/carriers/*`, `docs/integrations/*`, `docs/shipments/RUNBOOK.md` |

**OTO reference:** `docs/oto-reference/NOTES.md`, the layout and behaviour of every OTO page written in our own words from a read-only look at the owner's OTO account (2026-10-28). No screenshots are stored because the OTO lists show real customer data. The QBox panel copies that structure. It does not copy OTO's logo, art or wording.

## 2. Feature list: built vs gap

Legend: **built** = code + tests locally (unpushed, flags OFF), **partial**, **new**.

| Brief item | Status | Where / what is missing |
|---|---|---|
| Carrier adapter interface + Aramex (quote, create, label, track, pickup, cities) | built | `shipping/adapters/aramex.py`, `aramex_env.py`; shared contract tests against a local fake server |
| Aramex cancel shipment | built as ops task | Aramex has no cancel-shipment call in its collection; cancel = `PENDING_MANUAL` ops task + wallet refund |
| Raw carrier call log, secrets redacted | built | `shipping.CarrierApiCall` |
| Sandbox-only; live is config only | built | `ARAMEX_ENVIRONMENT` + live creds + `carriers.aramex.live_confirmed` (owner-only) + PRODUCTION account |
| Recorded sandbox fixtures | **gap** | fixtures are constructed, never recorded; needs the UAT PIN/password (M2) |
| Status normalisation (Pending ... Canceled) | partial | mapping exists (`CarrierStatusMapping`); **At Locker** and **Out for Delivery** to be checked as merchant tabs/filters (M2) |
| Shipments: list, filters, bulk, labels, CSV, retry, cancel, returns, reship, claims | built | API `/api/v1/merchant-shipping/`, panel `/shipments*` |
| COD record + reconciliation + payouts | built | `CodRecord`, `CodRemittance`, `CodPayout` (money flags OFF) |
| Wallet: hold/charge on ship, refund on cancel, ledger, top-up, block when short | built | `financial.CreditAccount` (decision S1), top-up via checkout registry (`shipping.wallet_topup_enabled` OFF) |
| Wallet invoices | partial | ZATCA invoices per charge exist; merchant **invoice list page** under Settings > Wallet is new (M3) |
| Pricing: carrier cost 15 SAR + platform fee 5 SAR, per merchant/carrier/zone | partial | `RateCardEntry` + `ShipmentPricingRule` (scoped by account and zone) exist; seed the 15 + 5 defaults as data, expose them (M3) |
| Merchant customer-facing rates (flat, per city, free over threshold) + below-cost warning | **new** | M5 |
| Salla OAuth, install/uninstall, refresh, webhooks with signature check, queue, idempotency, backfill, reconcile | built | `sales_channels` (`WebhookInboxEvent` dedupe, `SyncRun`, `OutboundSyncTask`) |
| Salla `shipment.creating` / `shipment.cancelled`, push-back (AWB, tracking, status) | built | `ChannelShipmentRef`, `channel_pushback` (`shipping.channel_pushback_enabled` OFF) |
| Salla shipping routes / checkout rates | **new, unverified** | earlier research found no checkout-rate API; M5 re-reads docs.salla.dev (Shipping Routes) first |
| Zid adapter | built (beyond a stub) | orders, webhooks, status push-back; delivery options not built |
| Smart lockers: merchant-owned devices, compartments, delivery to locker, pickup code/QR | partial | `hardware_devices.Device/Compartment`, `shipments` delivery executions, access sessions, locker portal and device simulators exist; **merchant locker inventory page, "deliver to my locker" on a merchant shipment, uncollected/expiry handling for it** are new (M6) |
| SMS/WhatsApp to customer | partial | email notices built; WhatsApp context exists in `accounts`; provider interface for customer SMS/WhatsApp new (M6) |
| Home: greeting, 3 quick actions, Needs action, Quick overview counters with date range | **new** | M1 (counters from existing tab counts + date filter) |
| Top bar: Ctrl+K search, Create Shipment, wallet dropdown, notifications, language, theme | partial | language/theme/notifications exist; Ctrl+K palette and wallet dropdown new (M1) |
| Sidebar Main/Settings tabs | **new** | M1 (restructure, existing routes kept) |
| Integrations: sales channels, shipping partners page | partial | channels page built; shipping partners (read-only status, carrier names behind `shipping.show_carrier_names`) new (M4) |
| Performance: dashboard, analysis, reports CSV/PDF | partial | admin reports API exists; merchant reports + pages new (M7) |
| Customer service tickets linked to shipments | **new** | `/support` page exists without a ticket model (M7) |
| Settings: company profile, users/roles, pickup addresses, shipping rules, notifications, API keys, wallet + invoices | partial | profile, team, warehouses, shipping settings exist; API keys, notification preferences, invoices page new (M3/M7) |
| Audit log, rate limits, validation, error envelope, OpenAPI | built | `activity_log`, DRF throttles, standard error envelope, drf-spectacular |
| RUNBOOK | partial | `docs/shipments/RUNBOOK.md`, `docs/carriers/runbook.md`, `docs/integrations/local-run.md`; new consolidated `docs/RUNBOOK.md` (M7) |

## 3. Data model: brief name → existing model

| Brief table | QBox model |
|---|---|
| companies | `accounts.Merchant` (+ `Account`) |
| users, roles | `accounts.AccountMember` capabilities, `rbac` |
| sales_channel_connections | `sales_channels.ChannelConnection` |
| customers, addresses | `merchant_customers.Customer`, `CustomerAddress` |
| orders, order_items | `channel_orders.ChannelOrder` (items in the order payload) |
| shipments, shipment_events | `shipments.Shipment`, `ShipmentEvent`, `ShipmentTrackingEvent` |
| carrier_accounts | `shipments.CarrierAccount` |
| carrier_requests_log | `shipping.CarrierApiCall` |
| pickups | `shipping.Pickup`, `PickupShipment` |
| returns | `Shipment` with kind RETURN |
| wallets, wallet_transactions | `financial.CreditAccount` + ledger entries |
| pricing_rules | `shipping.ShipmentPricingRule`, `RateCardEntry` |
| lockers, locker_compartments, locker_assignments | `hardware_devices.Device`, `Compartment`, `shipments.DeliveryExecution` / `QboxAccessSession` |
| notifications | `notifications.Notification` |
| webhook_events | `sales_channels.WebhookInboxEvent`, `shipping.CarrierWebhookEvent` |

**New tables (additive migrations only):**
- `shipping.CustomerShippingRate` (merchant, kind FLAT/CITY/FREE_OVER, city nullable, amount_halalas, threshold_halalas, active, synced_at, channel_ref) (M5)
- `support.Ticket`, `support.TicketMessage` (merchant, shipment nullable, category, status, priority, author, body, attachments) (M7)
- `accounts.MerchantApiKey` (merchant, prefix, hashed secret, scopes, last_used_at, revoked_at; secret shown once) (M7)
- `notifications.MerchantNotificationPreference` (merchant, event, channel, enabled) (M7)
- merchant locker link if `Device` ownership is not already queryable per merchant (checked in M6 before adding anything)

## 4. API list (new only; everything else exists under `/api/v1/merchant-shipping/` and `/api/v1/integrations/`)

| Method | Path | Milestone |
|---|---|---|
| GET | `/api/v1/merchant-shipping/overview/?date_from=&date_to=` (counts per tab in the range, open needs-action count) — **built M1** | M1 |
| — | Ctrl+K search: no new endpoint; uses the shipments list `q` (reference, tracking no., recipient, store order no.); pages and actions are client-side | M1 |
| GET | `/api/v1/merchant-shipping/offers/` (offers table: service, pickup/drop-off method, delivery method incl. "my QBox locker", ETA, price) | M2 |
| GET | `/api/v1/merchant-shipping/failed-deliveries/` (Customer service tab) | M7 |
| GET/POST/PATCH | `/api/v1/merchant-shipping/boxes/` (saved box sizes, default box) | M3 |
| GET/POST/PATCH | `/api/v1/merchant-shipping/automation-rules/` (choose service by weight/city/channel) | M5 |
| GET | `/api/v1/merchant-shipping/partners/` | M4 |
| GET/POST/PATCH/DELETE | `/api/v1/merchant-shipping/customer-rates/` | M5 |
| POST | `/api/v1/merchant-shipping/customer-rates/sync/` (Salla routes, if the docs confirm) | M5 |
| GET | `/api/v1/merchant-shipping/lockers/` (+ compartments, availability) | M6 |
| GET/POST | `/api/v1/support/tickets/`, `/{id}/messages/` | M7 |
| GET | `/api/v1/merchant-reports/{shipments,cod,wallet,performance}/?export=csv|pdf` | M7 |
| GET/POST/DELETE | `/api/v1/merchant-api-keys/` | M7 |
| GET/PUT | `/api/v1/merchant-notification-preferences/` | M7 |
| GET | `/api/v1/merchant-shipping/wallet/invoices/` | M3 |

## 5. Page list (merchant panel)

Mirrors the OTO information architecture (`docs/oto-reference/NOTES.md`). Existing QBox routes are kept and redirected where a path changes.

**Main tab**
- Home `/` (M1)
- Shipping: Shipments `/shipments/<tab>` (built; restyle to the OTO toolbar with bulk Orders/Notify/Print/Tools menus, inline column filters, filter chips in M2), Returns (built, tabs restyled M7), Price calculator (built; offers table M2), Customer service `/customer-service` (failed deliveries + customer feedback, M7)
- **Lockers** (QBox-only group): My lockers `/lockers`, locker deliveries (M6)
- Integrations: Sales channels (built; card grid restyle M4), Shipping partners (M4)
- Performance: Dashboard, Analysis, Reports `/performance/*` (M7)

**Settings tab**
- Account: My profile, Company, Notifications (M7)
- Payments: Wallet and invoices (M3), COD wallet (built API, page M3)
- Management: Pickup addresses / warehouses (built), Users and roles (built), Boxes (M3), Printing (label size, built in shipping settings)
- Shipping: Shipping rules and automation (M5), Customer shipping rates (M5)
- Communication: customer SMS/WhatsApp/email notices (M6)
- Data: uploads and downloads logs (M7)
- Developers: API keys, webhooks (M7)
- Support tickets to QBox: existing `/support` (tickets M7)

**Top bar**: Ctrl+K palette (pages, actions, order/shipment lookup), Create Shipment, wallet dropdown (balance, top up, COD wallet, transactions), notifications, AR/EN, light/dark (M1).
**Skipped from OTO on purpose**: promo/upgrade banners, own-rate carrier accounts (QBox is shipper of record), the 30-channel marketplace (only Salla, Zid), brands, products, return portal, customisable pages.

## 6. Milestones (re-cut to the gaps; one commit or more per milestone, each with its gate)

| # | Scope | Verified by |
|---|---|---|
| M1 | OTO-style shell: sidebar with Main/Settings tabs and collapsible groups (every entry above, "coming soon" for pages of later milestones), Home (greeting, 3 quick actions, Needs action, Quick overview 4×2 with date range and View links), top bar (Ctrl+K palette, wallet dropdown); `merchant-home/overview` and `merchant-search` APIs | backend tests (scoping, counts by range), panel unit tests, Playwright 1280/360 EN/AR light/dark |
| M2 | Aramex against real UAT: smoke run, **record** scrubbed fixtures, fix response parsing, label report id, status list incl. At Locker / Out for Delivery | `aramex_sandbox_smoke --record`, contract tests on recorded fixtures |
| M3 | 15 + 5 SAR defaults as seed data per merchant/carrier/zone, invoices list, wallet transactions page | pricing unit tests |
| M4 | Shipping partners page; Salla app-type/scope check against current docs; Salla webhook simulator command for local testing | simulator replays + idempotency tests |
| M5 | Customer shipping rates (flat/city/free-over) with below-cost warning; Salla routes sync **only if docs confirm the API**; calculator shows both QBox cost and customer rate | unit tests; doc citations in `shipping-in-stores.md` |
| M6 | Merchant lockers page, "deliver to my locker" on merchant shipments (compartment assignment, pickup code/QR, expiry/uncollected → return to merchant), customer SMS/WhatsApp provider interface with a log-only provider | tests with the existing device simulators; no Qbox-Hardware change |
| M7 | Tickets, merchant reports (CSV/PDF), Performance pages, notification preferences, API keys, `docs/RUNBOOK.md`, hardening | full backend gate + panel gate |

## 6b. Owner decisions (2026-10-28)

- Work on branch `feature/oto-parity` in each repo (worktrees `.worktrees/backend-oto`, `.worktrees/panels-oto`); nothing merged to main. Unpushed main work backed up to `wip/backup-2026-10-28` (backend 15a527c6, panels 3cf5195).
- Same structure, flows and density as OTO; a better, modern UI with QBox brand, colours and wording. The product is OTO **plus the QBox locker hardware**: lockers get their own Main-tab group, a Home card, and a "deliver to my QBox" offer (M6).
- Carrier names are shown to merchants by default (`shipping.show_carrier_names` ON), like OTO's offers table (M2).
- Platform fee stays a pricing markup, but invoices, wallet transactions and the offers/price breakdown show two lines: "Shipping 15 SAR" and "Platform fee 5 SAR" (M2 offers, M3 invoices and wallet).
- After each milestone: short summary, gate results, EN + AR screenshots of new pages; owner reviews before the next milestone.

## 6c. Status

| # | Status |
|---|---|
| M1 | built on `feature/oto-parity` (see commits); awaiting owner review |
| M2 | next; UAT PIN/password go in `Qbox-Backend/.env` (owner) |

## 7. Defaults chosen (no answer needed unless you disagree)

- Existing stack and app layout (no TypeScript backend, no new `carriers` app); brief table names map to existing models (section 3).
- Env names: existing `ARAMEX_ENVIRONMENT=sandbox|live`, `ARAMEX_*` credentials; `.env.example` documents the brief's names next to the real ones. Going live stays an env + platform-setting change (the owner-only `live_confirmed` switch stays).
- Label `ReportID`: configurable; brief says 9201, the Aramex Postman collection used 9729. M2 tries both on UAT and keeps the one that works.
- Platform fee 5 SAR = a fixed markup in `ShipmentPricingRule`, not a separate usage charge (design S2 unchanged), shown as its own line (owner decision above).
- Lockers reuse the existing device model and simulators; a merchant's locker is a QBox device bought through the existing setup journey.
- All new money and store-write paths ship behind flags, default OFF; nothing is pushed until you say.
- Work is committed on `feature/oto-parity` with explicit paths, in separate worktrees; the uncommitted standards-refactor files in the backend main checkout are never touched.

## 8. Decisions that block

1. **Aramex UAT PIN and password** (blocks the live UAT part of M2 only): the owner adds them to `Qbox-Backend/.env`.

## 9. Phase 2 (2026-10-28, orchestrator brief): multi-agent run to close PARITY.md

Streams, file ownership, frozen enums and API shapes: `docs/oto-parity/STREAMS.md`. Device contract: `contracts/mqtt/device-control-plane-v2.md` (frozen for backend + simulator; firmware review pending).
Agents A (OTO audit), B (shipping backend), C (channels + developer APIs), D (merchant panel), E (devices, backend + panel) run in parallel on their own branches; F (QA/E2E) starts after the first merge. The lead merges into `feature/oto-parity` and pushes it so CI runs the full gates (local machine: one heavy job at a time).

Defaults chosen in phase 2 (owner may override):
- **Merchant-locker codes stay `QL1` (HMAC-SHA256, server-verified, online only)** instead of Ed25519. They already meet the other token rules (unguessable, bound to device + compartment + shipment + purpose, single use, 72 h expiry, revoked on cancel/reship/return, no order number inside). Ed25519 adds value only when the device verifies offline, which addendum A1 §4 rules out for now; `Q2` Ed25519 tokens (locker-device v2) remain the path if offline opening is wanted. The QR stays version 4 (easier to read from a phone screen).
- **Device commands are Ed25519-signed** (a command keyset separate from token keys) and Wi-Fi passphrases are sealed to the device certificate's public key (ECIES); the backend keeps no clear password.
- Scan validation and parcel-moving door events stay on HTTPS mTLS (addendum A1); MQTT v2 carries telemetry, alerts, Wi-Fi, stream control and command acks.
- Live view: on-demand device publish to the existing MediaMTX, WebRTC through the existing WHEP proxy, HLS fallback, 2 viewers per camera, no recording.

Blocker found 2026-10-28: **the VPS is not a separate dev environment.** It runs one stack (`qbox-development-*` containers, `main` at `3b4f92c5`), and `backend.qbox.sa`, `dev.qbox.sa` (same server block), `merchant.qbox.sa` and `super-admin.qbox.sa` serve real merchants from it. Deploying `feature/oto-parity` there is a production deploy (stop-and-ask). Options for the owner: (a) a second, isolated staging stack on the VPS (own compose project, DB, Redis, ports, `staging.qbox.sa` + `staging-merchant.qbox.sa`), built only after a DB backup, with RAM/CPU headroom checked first (VPS has 2 cores, ~5 GB available, a 20 % CPU cap history); (b) a separate small staging VPS; (c) wait and deploy with the main release. Until then `docs/DEPLOY-DEV.md` documents the inspected layout and the staging plan, and nothing is deployed.

Defaults chosen for shipping rule fallbacks (GAPS G-080, design `Qbox-Backend/docs/shipping/rule-fallbacks-design.md`, 2026-10-28; owner may override):
- A second wallet charge is allowed only after the first charge's refund is posted. Refunds of wallet-paid orders are internal credits and immediate; card-paid orders are never auto-shipped.
- The merchant is notified only when every allowed carrier has failed. Each fallback attempt is a line in the shipment history.
- At most 2 fallbacks per shipment (3 carriers tried at most).
- Fallbacks (1) rebook after a refused booking and (2) rebook after a carrier cancellation before pickup are built behind the new platform flag `shipping.auto_ship_fallbacks_enabled` (OFF; the owner turns it on, and it only works while `shipping.auto_ship_enabled` and the merchant switch are ON). (3) not picked up in time is an ops task and a merchant notice only: no automatic money movement, because Aramex has no cancel call.
- An unknown booking outcome never triggers a fallback.
