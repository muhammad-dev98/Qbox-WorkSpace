# OTO → QBox parity tracker

One row per OTO page or feature from `NOTES.md`. Status: **done**, **partial** (what is missing), **todo** (milestone or owning agent), **skipped** (on purpose, with the reason), **blocked** (with the reason).
"100%" = every row is done or skipped with a reason. Updated after every milestone.
Owning agent letters (phase 2, `docs/oto-parity/STREAMS.md`): **B** shipping backend, **C** channels + developer APIs, **D** merchant panel, **E** devices. Gap tickets with the exact work: `GAPS.md`.

Last update: 2026-10-28, after M6 + agent A full OTO pass (rows marked *new* were added in that pass; no status was raised).

## QBox differences on purpose

| # | OTO | QBox | Status |
|---|---|---|---|
| Q1 | Own-rate carrier accounts, "with my rates" shipments, free own-rate shipment allowance, carrier marketplace with Connect | QBox is shipper of record; only QBox-contracted carriers, priced by QBox | skipped: product decision (no merchant carrier accounts, no own rates) *new* |
| Q2 | Locker as a carrier service (Redbox-style "locker drop-off / pickup by customer (locker)") | QBox smart locker, **one door per shipment**, signed single-use codes | skipped as OTO behaviour; QBox-only locker flow in L1 *new* |
| Q3 | (none in OTO) | **Devices** section: merchant lockers, telemetry, cameras, alerts, remote open (contract `device-control-plane-v2`) | QBox-only: todo (E) *new* |

## Shell

| # | OTO | QBox | Status |
|---|---|---|---|
| S1 | Sidebar with Main / Settings tabs, grouped menus | `views/Sidebar` + `features/shell/navigation.tsx`, segmented tabs | done (M1) |
| S2 | Plan/modules card at the sidebar bottom (opens a Pricing page with module toggles) | — | skipped: QBox plan lives on Subscription; not a navigation item |
| S3 | User card (name, role, menu) | existing `UserDropdown` in the top bar | done |
| S4 | Global search, Ctrl K, command palette: grouped results (Pages, Shipping partners, Reports, Actions, Sales channels), breadcrumb path under each result, deep actions (print label, cancel, reverse shipment, split…), Clear | `CommandPalette` (pages, actions, shipments by ref / tracking / recipient / store order) | partial: no group headings with breadcrumbs, no reports/partners results, few deep actions (D, G-042) |
| S5 | Create Shipment button in the top bar | top bar, primary | done (M1) |
| S6 | Wallet pill + dropdown (credit, add credit, free shipments counter, COD wallet) | `WalletMenu` (balance, top up, COD, transactions) | partial: free-shipments counter skipped (QBox has no free-shipment allowance) |
| S7 | Notifications bell with unread count | — | todo (B + D, G-040) |
| S8 | Language switch | existing `LanguageSwitcher` (AR RTL / EN) | done; Turkish skipped (not a QBox market) |
| S9 | Dark / light | existing `ThemeModeToggle` | done |
| S10 | Floating Help tab | Support page in Settings › Help | skipped: no live chat provider; Support page instead |
| S11 | Communication Center page (bell target): tabs notifications (unread badge) / announcements / order comments; all-read-unread filter; list + detail split; new order comment | `/notifications`, `GET notifications/?unread=true` | todo (D page G-040, B comments + announcements G-041) *new* |
| S12 | Access-restricted page state (outside plan or role): illustration, title, explanation, back-home button | permission guard | todo (D, G-088) *new* |
| S13 | Empty-state kinds: "nothing yet" with primary action vs "no results for these filters" with clear-filters hint | per page | partial: check each list page (D, G-018) *new* |

## Main tab

| # | OTO | QBox | Status |
|---|---|---|---|
| H1 | Home greeting + subtitle | `features/home/HomePage` | done (M1) |
| H2 | 3 quick-action cards | `QuickActions` | done (M1) |
| H3 | Promo / deals banner, upgrade banner, help cards | — | skipped: marketing content, not product behaviour |
| H4 | Shipments need action panel + empty state | `NeedsAction` (`/attention/`) | done (M1); refine: OTO groups items by problem type with a count and "view details" to a filtered list (B G-045, P3) |
| H5 | Quick overview, 8 counters, date range, View links | `QuickOverview` (`/merchant-shipping/overview/`) | done (M1) |
| H6 | (QBox only) My QBox lockers card | `QboxCard` | done (M1) |
| SH1 | Shipments: tabs with counts, tab in URL; OTO shows count badges only on in-flight tabs | `/shipments?tab=` | done (built earlier) |
| SH2 | Shipments header: Map view, Upload multiple orders (menu: template upload, Salla export upload), Add order | Map view, CSV upload, New shipment | done (built earlier); Salla-export upload variant todo (C + B G-014) |
| SH3 | Toolbar: Create shipment split button (new / platform rates / automatic / own rates) | Ship (selected) + New shipment + Upload CSV | done (M2); "automatic" comes with shipping rules (M5); own rates skipped: QBox is the shipper of record |
| SH4 | Bulk menus Orders / Notify / Print / Tools, disabled until selection, "N selected · Clear" | `ShipmentsParts.BulkMenu` | done (M2) as a frame; menu **contents** are short: see SH19–SH21 |
| SH5 | Inline per-column filter row, filter chips, column chooser, export | search, source, COD, Filters panel (status, dates, store), chips with Clear filters, columns, export | done (M2): filters sit in one panel above the table instead of a row inside the header (same filters, works at 360 px); missing filter fields in G-005 |
| SH6 | Row: Ship now button + ⋯ row menu | `RowActions` | done (M2); per-tab menu contents in SH12 |
| SH7 | Ship now flow: parcel step (box, L×W×H, weight stepper, add box, COD) → offers table | ship dialog: summary bar (destination, weight, COD) with Edit → offers table | done (M2): the parcel is edited on the shipment (Edit) since a QBox draft already holds it; multi-box: skipped (one parcel per shipment in QBox). Note: OTO saves the parcel to the order when prices are shown |
| SH8 | Offers table: courier (logo, rating, tag), pickup/drop-off, delivery method, ETA, price with list price, Select | `OffersTable` + quotes with service_id/carrier/methods/lines | done (M2): courier filter, Cheapest/Fastest; logos and ratings skipped (no carrier artwork may be copied; QBox has no rating data); struck list price skipped (no list price exists); "my QBox locker" delivery comes in M6; filters for pickup method / delivery method / price range todo (D, G-024) |
| SH9 | Status pills per shipment status | `STATUS` tones | done; icon inside the pill todo (D, G-086, P3) |
| SH10 | Per-tab default column sets (pending, awaiting pickup, currently shipping, on hold, delivered, returned, canceled, all) | `/shipments?tab=` single column set | todo (D G-002, B row fields G-003, G-004) *new* |
| SH11 | Column chooser with ~45 optional columns + Reset columns | Columns menu | partial: QBox offers few columns; add the order/address/money/parcel fields QBox holds (D G-006, B G-003) *new* |
| SH12 | Row ⋯ menu differs per tab (pending: edit, view, create shipment ›, orders ›, notify ›, print ›, tools ›, cancel order; awaiting pickup: mark picked up / delivered, check status, print labels, cancel shipment; delivered: return ›, return-request link) | `RowActions` | partial (D G-007, B G-008) *new* |
| SH13 | View order modal with tabs receiver / order details (products table, boxes) / shipping details (tracking URL copy) / status history (origin→destination, time in transit, event table with location) / comments; Print | shipment detail page | partial: align sections, add event location + description, comments (D G-010, B G-011) *new* |
| SH14 | Add order modal: 2 steps (receiver contact + national address with short code and fill-from-map; order details: number, date, payment method, value, warehouse, invoice number, products, boxes) | New shipment form | partial: check short address code, products table, invoice number (D G-012, B G-003) *new* |
| SH15 | Create shipment wizard page (address details → shipment details → shipping rates) from the top bar; sender location + "different address" toggle; saved-contact search | top bar Create shipment | partial: verify the top-bar flow reaches offers in one place (D, G-013) *new* |
| SH16 | Upload orders modal: template download link, drop zone (xlsx/xls, 1 file, 100 MB), optional description, result in Data uploads | Upload CSV | partial: xlsx + description + link to the upload log (B G-014, D G-009) *new* |
| SH17 | Map view: date range, address search on the map, clustered markers, "scan this area", locate me, List view toggle | Map view | done (built earlier); cluster/scan-area polish (D, G-015, P3) *new* |
| SH18 | Fine carrier status vocabulary (~40 statuses incl. reverse legs) as pills and multi-select status filter per tab | frozen enum (~25) + tab mapping | partial: expose carrier sub-status label and filter by it (B G-016, D G-017) *new* |
| SH19 | Bulk/row Orders menu: update sender location, put on hold / release, mark as delivered, mark as picked up, synchronise with store, split order, bulk update, check shipment status | Ship, Export, Cancel | todo (B endpoints G-008, D menus G-009) *new* |
| SH20 | Print menu: shipping label, return label, order details with label, carrier pickup list, order details, pick list PDF, international proforma | Print (label) | partial: return label, pick list, carrier pickup list, order details sheet (B G-019, D G-009) *new* |
| SH21 | Tools menu: add comment, status history, order items, COD confirmation | Tools | partial: comments + order items views (B G-011, D G-010) *new* |
| SH22 | Table density: ~47 px rows, 13 px text, one line per cell with ellipsis, links for id/address/shipment number | rows ~100 px with wrapped recipient and address | todo (D, G-001) *new* |
| SH23 | Default "last 30 days" date chip on Delivered / Returned / All | Created between chip | done (M2) *new* |
| R1 | Returns: tabs In progress / Returned / Completed / Rejected-canceled, toolbar, filter chips, columns | `/shipments/returns` | todo (B `merchant-shipping/returns/` G-021, D page G-020) |
| R2 | Returns actions: manage return, create reverse shipment, proceed to refund, update sender location, mark as returned, approve / reject return, cancel shipment; print return label / return details | — | todo (B G-021, D G-020) *new* |
| R3 | Return fields: method pickup / drop-off / in-store; type partial / full; approval waiting / approved / waiting return shipment / rejected; customer reason + comment; carrier return reason; return category | frozen enum: method PICKUP/DROPOFF/LOCKER, type RETURN/EXCHANGE, approval PENDING/APPROVED/REJECTED | partial: enum differs from OTO; lead to decide (B, G-022) *new* |
| R4 | Delivered row: create return order, get a return-request link to send the customer | — | todo (B G-023, D G-007) *new* |
| PC1 | Price calculator: form (order search, origin, destination, box, dims, weight, add box, COD) → offers table | `/price-calculator` | done (M2): order search skipped (Ship now prices an order directly); box presets come with Boxes (M3) |
| CS1 | Customer service: Failed delivery orders tab | `/customer-service` | done (M7): on-hold shipments by status, try again with a corrected phone, return to sender; OTO columns + Total row (D, G-030, P3) |
| CS2 | Customer service: Customer feedback tab | `/customer-service` | skipped: QBox does not collect customer feedback yet (the tab shows an empty state) |
| I1 | Sales channels: All / Connected tabs, search, card grid, Explore | `/sales-channels` (catalog grid, connected stores, search, sync health) | done (built earlier); only Salla and Zid listed: the other OTO channels are skipped (QBox integrates Salla and Zid only) |
| I2 | Shipping partners: More connections / Connected, filters, carrier tiles | `/shipping-partners`, `/merchant-shipping/partners/` | done (M4): connected tiles with Live/Sandbox and services; own-account connections, country/service filters skipped (QBox is shipper of record, one carrier today) |
| I3 | Connected channel row: enable toggle, ⋯ edit credentials / match pickup locations / sync orders / remove; show-active-only | connected stores list | partial: check match-pickup-locations and manual sync (C G-083) *new* |
| I4 | Channel detail page: header, about, numbered how-to-connect stepper with video, Connect | catalog card | partial: Salla/Zid detail page with steps (D, G-084, P3) *new* |
| I5 | Partner detail page: available services as cards (service type tag, description) | partner tile with services | done (M4) as tile content; own Connect skipped (Q1) *new* |
| I6 | Connected partner row: toggle, Edit, ⋯ city coverage / SLA configuration | — | skipped for toggle/Edit (Q1); city coverage view optional (D, G-085, P3) *new* |
| P1 | Dashboard: widgets (number of orders, overview with compare period, processing donuts, distributions, top destinations, carriers, warehouse, channels, payment method) | `/performance/dashboard` | todo (B `dashboard/` G-053, D page G-050) |
| P1a | Dashboard Manage widgets drawer: search, type filter, drag order, duplicate, show/hide, reset, save | — | todo (D G-051, P3) *new* |
| P1b | Dashboard section filters (destination country/city, warehouse, branch, brand, channel, payment method), date presets (today, 7, 14, 30, custom), compare-with range | — | todo (B params G-053, D UI G-050) *new* |
| P2 | Analysis: tabs Overview, SLA, Delivery company, Shipping accounting, Sales, Receiver details; aging charts | `/performance/analysis` | todo (B `analysis/?tab=` G-061, D tabs G-055…G-060) |
| P2a | Analysis Overview: 3 counters, pickup + delivery aging, pending by carrier (short/medium/long delay), pending shipments table (16 columns) | — | todo (D G-055, B G-061) *new* |
| P2b | Analysis SLA: avg preparation / pickup / delivery time + success %, three breach charts by date | — | todo (D G-056, B G-061) *new* |
| P2c | Analysis Delivery company: performance table (12 metrics) + distribution chart | — | todo (D G-057, B G-061) *new* |
| P2d | Analysis Shipping accounting: total and average fees, fees and COD collected charts (OTO splits platform vs own rates; QBox has one kind) | — | todo (D G-058, B G-061) *new* |
| P2e | Analysis Sales: order value summary, payment type pie, top 5 cities, monthly average order value | — | todo (D G-059, B G-061) *new* |
| P2f | Analysis Receiver details: phone lookup → customer summary counters + orders table | `merchant_customers` | todo (C lookup G-062, D tab G-060) *new* |
| P3 | Reports: Orders / Shipments tabs, report cards with Generate, files in Data downloads | `/performance/reports` | todo (B `reports/` G-066, D page G-065) |
| P3a | Report generate patterns: date-interval dialog with Export / View, or an inline report page (table, filters, export) | — | todo (B G-066, D G-065) *new* |

## Settings tab

| # | OTO | QBox | Status |
|---|---|---|---|
| A1 | My profile | Account settings | done (existing) |
| A1a | Profile security: verify email and phone, change password, two-factor, passkey | Account settings | partial: check verify + 2FA; passkey skipped (D, G-074, P3) *new* |
| A2 | Company (logo, name, verification) | Account settings + Business verification | done (existing) |
| A3 | Brands | — | skipped: QBox merchants ship under one business name |
| A4 | Notification settings (per event, in-app / email toggles; groups order management, shipping management, payments and charges, announcements) | `/settings/notifications` | todo (B `notifications/preferences/` G-069, D page G-070) |
| PY1 | COD wallet (upcoming transfer, balance, withdrawn, bank alert, transactions) | `/shipments/cod` (cash by stage, records, statements) | partial: same information; the three-card OTO layout is a restyle (D, G-071) |
| PY2 | (QBox) Wallet transactions and invoices with "Shipping" / "Platform fee" lines | `/settings/wallet`, `wallet/transactions/`, tax invoice lines | done (M3): invoices fall back to one line only when per-line VAT would not match the paid order |
| M1 | Warehouses (table, map, bulk upload, add) | `/warehouses` | done (existing); serving radius, preparation time, operational hours columns and the 3-step add form to check (D, G-072, P3) |
| M2 | Users (name, email, phone, type, status, 2FA) | team in Account settings | done (existing); user code / job title skipped |
| M2a | User types: company admin, warehouse user, customer service user, brand manager (fixed, no matrix) | memberships + capabilities | partial: existing team roles look equivalent, not verified in this pass (D to confirm); brand manager skipped (A3) *new* |
| M3 | Products (+ categories, HS code, barcode, variants) | Store orders show products | skipped: catalogue stays in Salla/Zid |
| M4 | Boxes (saved sizes, default) | `/settings/boxes`, `/merchant-shipping/boxes/` | done (M3); also offered in the price calculator |
| M5 | Printing templates (invoice + label, template picker, edit settings) | label size in Shipping settings | partial: A4 / thermal only; custom templates skipped |
| RS1 | Return portal, customisable pages (tracking, feedback, undelivered attempt, delivery slot) | — | skipped: customer self-service portal is out of scope for this brief |
| C1 | SMS / Email / WhatsApp setup (brand, provider, status, message types with toggle + edit + preview, send test) | customer notices (email) | todo (M6 left it at provider interface + log-only; B G-075, D G-076) |
| C2 | SMS provider marketplace, connected providers, email accounts, WhatsApp connections and templates | — | skipped: QBox sends customer notices through its own provider *new* |
| D1 | Data uploads / downloads logs (upload shortcut tiles; columns type, failed, success, total, completed, description, result file, status; downloads: name, records, requested, status) | — | todo (B `data-transfers/` G-014, D page G-077) |
| SA1 | Reason settings (7 reason lists, per language) | — | skipped: fixed reason lists in QBox; cancel / on-hold reasons still shown on rows (B, G-078) |
| SA2 | Shipping automation rules + delivery company feasibility | `/settings/shipping-rules` | done (M6): rules by delivery method, cities, weight, COD/prepaid, store; first match by priority; auto-ship (cheapest, fastest, or to the locker) needs the merchant switch AND platform flag `shipping.auto_ship_enabled` (both OFF) |
| SA3 | Rule status "test mode" and an Automation test dialog (order number + reverse toggle → which rule matches) | — | todo (B G-079, D G-082) *new* |
| SA4 | Rule fallback scenarios: retry next carrier on creation failure, on carrier cancel, reassign if not picked up in time | — | todo (B, G-080; behind a flag) *new* |
| SA5 | Rule condition catalogue (~50 types: order value, items quantity, boxes, payment type, origin/destination geography, store, day of week, creation time window, SKU, tags, short address code…) | delivery method, cities, weight, COD/prepaid, store | partial: add order value, payment type, day/time window, SKU (B G-081, D G-082) *new* |
| SA6 | Sort rules (drag order) and "orders matched" count per rule | priority field | partial (D G-082, P3) *new* |
| API1 | API integrations, connected tokens, API docs, webhooks | `/settings/api-keys` | todo (C `merchant-api/keys/` G-094, D page G-087) |
| API2 | Connected tokens list with search | `merchant-api/keys/` | todo (C G-094, D G-087) *new* |
| API3 | Webhooks table + add form (URL, status, method POST/PUT, secret, authorization key, type: order status / shipment error / inventory / new orders / credit transaction, timestamp format) | `merchant-api/webhooks/` | todo (C G-094, D G-096) *new* |
| LG1 | System logs (shipment errors, webhook errors, pickup request logs) | — | todo (B G-089, C webhook errors G-095, P3) *new* |
| LG2 | Integration logs (store update success / error) | sync health on sales channels | partial (C G-095) *new* |
| LG3 | Notification logs (SMS / email sent, provider response) | — | todo (B G-089, P3) *new* |

## Devices (QBox only)

| # | Item | Status |
|---|---|---|
| L1 | (QBox only) Lockers inventory, deliver to my locker, pickup code, expiry: `/lockers`, shipment detail | done (M6): delivery method from the Salla checkout option; send to locker reserves the door (the QBox locker has one door: one order at a time); signed QL1 DROP-OFF / PICKUP / RETRIEVE codes (bound, single use, 72 h pickup with reminders, uncollected returns to the merchant, revoked on cancel and re-issue); scan audit, lockout, tamper and reuse incidents; pickup page `/pickup/<code>/`; Salla push-back (in locker = delivering, collected = delivered). Device side: contract addendum `contracts/api/locker-device-v2-addendum-merchant-lockers.md` (firmware not started). Customer SMS/WhatsApp: provider interface, `log` until a provider is contracted (email is sent) |
| DV1 | Devices list and detail (online, last seen, firmware, network, compartments, alerts, site; telemetry, cameras, commands) `/devices` | todo (E, G-090) *new* |
| DV2 | Locker delivery shown in offers and filters the OTO way (service tag "locker", delivery method "pickup by customer from a locker", in-transit "at locker" badge) | partial: badge done (M6); offers tag + delivery-method filter option todo (B G-091, D G-024) *new* |
| DV3 | Locker scan log and compartments use the shared list conventions (filters, export, pager, density) | todo (E, G-092, P3) *new* |

## Integrations (backend)

| # | Item | Status |
|---|---|---|
| X1 | Aramex UAT end to end (rate, create DOM + COD, label 9201/9729, track, pickup, cities) with recorded fixtures | **blocked**: Aramex test hosts refuse connections from 69.62.125.223 and 103.229.253.74 (IP allowlist). Ready: UAT host accepted, label fallback 9201→9729, read retries, unknown codes → On hold, probe script for recording fixtures |
| X2 | Salla demo store end to end | **in progress**: dev VPS deploy approved 2026-10-28, waiting for a green full gate on the branch; carrier booking still needs Aramex UAT; ready: demo store connected (demostore.salla.sa, ACTIVE, shippings.read_write granted), webhooks reach backend.qbox.sa, simulator `salla_simulate_webhook` for local runs |
| X3 | Salla shipping routes / live checkout rates | skipped: docs.salla.dev documents only `GET /shipping/zones` (api-5394247) and no live-rates callback (doc-421119); instead customer rates live in QBox with margin and below-cost warning (M5), copied into the store by the merchant |
| X7 | Customer shipping rates (flat, per city, free over a total) with below-cost warning | `/settings/customer-rates`, `/merchant-shipping/customer-rates/`, calculator line | done (M5) |
| X4 | Zid adapter (orders, webhooks, status) | done (built earlier); delivery options todo (M4) |
| X6 | Default prices 15 SAR + 5 SAR, per merchant / carrier / zone | `seed_default_pricing` (dry run unless --apply), `ShipmentPricingRule.account` | done (M3); not run anywhere (owner decides) |
| X5 | AfterShip tracking | removed (owner, 2026-10-28): default tracking provider "none"; old rows kept as inactive data |
