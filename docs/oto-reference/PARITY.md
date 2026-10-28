# OTO → QBox parity tracker

One row per OTO page or feature from `NOTES.md`. Status: **done** (seen in code or a screenshot), **partial** (what is missing), **open** (not built yet), **skipped** (on purpose, with the reason), **blocked** (with the reason).
"100%" = every row is done or skipped with a reason. Updated after every milestone.
Owning agent letters (phase 2, `docs/oto-parity/STREAMS.md`): **B** shipping backend, **C** channels + developer APIs, **D** merchant panel, **E** devices. Gap tickets with the exact work: `GAPS.md`.

Last update: 2026-10-28, round 2 (agent A): every row re-audited against `feature/oto-parity` (backend `619b7d11`, panels `662963a`), the code in `.worktrees/panels-oto` / `.worktrees/backend-oto`, the screenshots in `scratchpad/shots2` + `shots/devices` and `docs/oto-parity/QA-REPORT.md`. A row is done only if seen in code or a screenshot.

## QBox differences on purpose

| # | OTO | QBox | Status |
|---|---|---|---|
| Q1 | Own-rate carrier accounts, "with my rates" shipments, free own-rate shipment allowance, carrier marketplace with Connect | QBox is shipper of record; only QBox-contracted carriers, priced by QBox | skipped: product decision (no merchant carrier accounts, no own rates) |
| Q2 | Locker as a carrier service (Redbox-style "locker drop-off / pickup by customer (locker)") | QBox smart locker, **one door per shipment**, signed single-use codes | skipped as OTO behaviour; the QBox-only locker flow is L1 |
| Q3 | (none in OTO) | `/devices` (list + detail), `merchant/devices` API | done: list and 6-tab detail seen in `shots/devices` (overview, telemetry, cameras, Wi-Fi, commands, activity) (E) |

## Shell

| # | OTO | QBox | Status |
|---|---|---|---|
| S1 | Sidebar with Main / Settings tabs, grouped menus | `views/Sidebar` + `features/shell/navigation.tsx`, segmented tabs | done (M1); seen in every screenshot |
| S2 | Plan/modules card at the sidebar bottom (opens a Pricing page with module toggles) | — | skipped: QBox plan lives on Subscription; not a navigation item |
| S3 | User card (name, role, menu) | existing `UserDropdown` in the top bar | done: user card top right (every screenshot) |
| S4 | Global search, Ctrl K, command palette: grouped results (Pages, Shipping partners, Reports, Actions, Sales channels), breadcrumb path under each result, deep actions (print label, cancel, reverse shipment, split…), Clear | `CommandPalette` (`features/shell/CommandPalette.tsx`): Pages with a breadcrumb hint, Actions, Reports, Carriers, Shipments (status history and label deep links), Clear | partial: grouped results seen in `shots2/shell/search`; no cancel / return / refresh-tracking deep actions and no sales-channel results (D, G-042) |
| S5 | Create Shipment button in the top bar | top bar, primary | done: black Create shipment button in the top bar |
| S6 | Wallet pill + dropdown (credit, add credit, free shipments counter, COD wallet) | `WalletMenu` (balance, top up, COD, transactions) | done: `WalletMenu` seen (`shots2/shell/wallet-menu`); free-shipments counter skipped on purpose (QBox has no allowance) |
| S7 | Notifications bell with unread count | `NotificationsBell` (unread badge + latest items, mark one / all read) | done: bell with count in every `shots2` screenshot; `GET notifications/?unread=true` (G-040) |
| S8 | Language switch | existing `LanguageSwitcher` (AR RTL / EN) | done; Turkish skipped (not a QBox market) |
| S9 | Dark / light | existing `ThemeModeToggle` | done |
| S10 | Floating Help tab | Support page in Settings › Help | skipped: no live chat provider; Support page instead |
| S11 | Communication Center page (bell target): tabs notifications (unread badge) / announcements / order comments; all-read-unread filter; list + detail split; new order comment | `/notifications` (Notifications / Announcements / Order comments, All / Unread / Read, mark all read, list + detail) | partial: seen in `shots2/oto/notifications-center`; read-only (no "new order comment"), announcements are text only (D G-040, B G-041 done) |
| S12 | Access-restricted page state (outside plan or role): illustration, title, explanation, back-home button | `shell/RestrictedState.tsx`, `forbidden.ts` | done in code (no screenshot of the state in this set) (G-088) |
| S13 | Empty-state kinds: "nothing yet" with primary action vs "no results for these filters" with clear-filters hint | per page | partial: empty states seen on shipments, customer service, devices; the "no results for these filters" variant is not separate from "nothing yet" on Returns / Webhooks (D, G-018) |

## Main tab

| # | OTO | QBox | Status |
|---|---|---|---|
| H1 | Home greeting + subtitle | `features/home/HomePage` | done (M1) |
| H2 | 3 quick-action cards | `QuickActions` | done (M1) |
| H3 | Promo / deals banner, upgrade banner, help cards | — | skipped: marketing content, not product behaviour |
| H4 | Shipments need action panel + empty state | `NeedsAction` (`/attention/`) | partial: panel shows single shipments (`shots2/home`: one draft); OTO's grouped problems with a count and a filtered link are not built (B + D, G-045 open) |
| H5 | Quick overview, 8 counters, date range, View links | `QuickOverview` (`/merchant-shipping/overview/`) | done (M1); seen in `shots2/home` |
| H6 | (QBox only) My QBox lockers card | `QboxCard` | done (M1) |
| SH1 | Shipments: tabs with counts, tab in URL; OTO shows count badges only on in-flight tabs | `/shipments?tab=` | done: eight tabs, counts only on in-flight tabs (`shots2/shipments/list`) |
| SH2 | Shipments header: Map view, Upload multiple orders (menu: template upload, Salla export upload), Add order | Map View, Upload Multiple Orders, Add Order buttons; `/shipments/new?tab=import` | partial: buttons seen; the import takes CSV only: no xlsx, no Salla-export variant, no description field (B + D, G-014) |
| SH3 | Toolbar: Create shipment split button (new / platform rates / automatic / own rates) | Ship (selected) + New shipment + Upload CSV | done: Create Shipment split button seen; own rates skipped (Q1) |
| SH4 | Bulk menus Orders / Notify / Print / Tools, disabled until selection, "N selected · Clear" | `BulkMenus` (Orders / Notify / Print / Tools, disabled until a selection, "N selected · Clear selection") | done: seen in `shots2/offers/orders-menu`; every item says how many selected rows allow it (code) |
| SH5 | Inline per-column filter row, filter chips, column chooser, export | per-column inline filter row (text, date, multi-select with search, min / max), chips, column chooser, export | done: seen in `shots2/shipments/filters` (the sample status header stacks two selects, see G-102) |
| SH6 | Row: Ship now button + ⋯ row menu | `RowActions` | done: Ship now + ⋯ in code (`RowMenu`); at 1280 px they sit off screen to the right (G-103) |
| SH7 | Ship now flow: parcel step (box, L×W×H, weight stepper, add box, COD) → offers table | `ShipDialog` + `ParcelStep` (box, L×W×H, weight stepper, COD) | done: `shots2/offers/parcel-step`; asking for prices does NOT save the parcel (unsaved edits, saved only on Ship); multi-box skipped |
| SH8 | Offers table: courier (logo, rating, tag), pickup/drop-off, delivery method, ETA, price with list price, Select | `OffersTable` + quotes with service_id/carrier/methods/lines | partial: offers table with service tag, Cheapest / Fastest, courier filter, price breakdown tooltip (`shots2/offers/ship-dialog`); no pickup-method / delivery-method / price filters; ratings and struck price skipped on purpose (D, G-024) |
| SH9 | Status pills per shipment status | `STATUS` tones | done: pills with a tone icon (`TONE_ICON`) seen in `shots2/shipments/list` |
| SH10 | Per-tab default column sets (pending, awaiting pickup, currently shipping, on hold, delivered, returned, canceled, all) | `TAB_COLUMNS` per tab (`features/shipping/labels.ts`) | done in code; All-tab columns seen in screenshots (G-002) |
| SH11 | Column chooser with ~45 optional columns + Reset columns | column chooser over 25 columns, searchable, Reset columns | partial: OTO offers ~45; missing customer phone / email, short address, district, boxes, weight, package size, SKUs, quantities, tax, discount, currency, comments, refs, preparation time (D + B, G-006) |
| SH12 | Row ⋯ menu differs per tab (pending: edit, view, create shipment ›, orders ›, notify ›, print ›, tools ›, cancel order; awaiting pickup: mark picked up / delivered, check status, print labels, cancel shipment; delivered: return ›, return-request link) | `RowMenu` built from `row.allowed_actions`: Orders, Return, Print, Notify, Tools groups, Cancel last in red | done in code (`ShipmentMenus.tsx`, backend `row_extras.ACTION_RULES`); manual mark delivered / picked up, split, bulk update, COD confirmation skipped on purpose; groups are flat labels, not fly-outs (G-007 / G-008) |
| SH13 | View order modal with tabs receiver / order details (products table, boxes) / shipping details (tracking URL copy) / status history (origin→destination, time in transit, event table with location) / comments; Print | `ShipmentDetailPage`: Receiver, Order, Shipping, Status history, Comments | done: all five tabs seen in `shots2/shipments/detail` (history has origin → destination, time in transit, description, location); items table with SKU, unit price, VAT in code |
| SH14 | Add order modal: 2 steps (receiver contact + national address with short code and fill-from-map; order details: number, date, payment method, value, warehouse, invoice number, products, boxes) | `/shipments/new` two steps: receiver details → order details; saved-customer picker | partial: step 1 seen (`shots2/shipments/new`: short address, district, street, building, secondary number, postal code, email); no fill-from-map, no country / phone-country picker; step 2 not in a screenshot (D G-012) |
| SH15 | Create shipment wizard page (address details → shipment details → shipping rates) from the top bar; sender location + "different address" toggle; saved-contact search | top-bar Create shipment → `/shipments/new` form | partial: one form, not OTO's 3-step wizard ending on the offers table; ship happens from the list or detail (D, G-013) |
| SH16 | Upload orders modal: template download link, drop zone (xlsx/xls, 1 file, 100 MB), optional description, result in Data uploads | Upload CSV | partial: CSV only (`shots2/shipments/import`): no xlsx, no description, no Salla-export variant; results go to Data uploads (B + D, G-014) |
| SH17 | Map view: date range, address search on the map, clustered markers, "scan this area", locate me, List view toggle | `MapView` + List / Map toggle | partial: map and toggle seen (`shots2/shipments/map`); no clustered bubbles or "scan this area" (known gap; D G-015) |
| SH18 | Fine carrier status vocabulary (~40 statuses incl. reverse legs) as pills and multi-select status filter per tab | Status header: status select + carrier sub-status select; row `carrier_status` | done: seen in `shots2/shipments/list` (G-016 / G-017) |
| SH19 | Bulk/row Orders menu: update sender location, put on hold / release, mark as delivered, mark as picked up, synchronise with store, split order, bulk update, check shipment status | hold (reason list) / release / change pickup location / sync / check status now in the row and bulk menus | done in code (`ShipmentMenus.tsx`, backend `merchant_order_action_views`); split, manual mark delivered, bulk update skipped (G-008) |
| SH20 | Print menu: shipping label, return label, order details with label, carrier pickup list, order details, pick list PDF, international proforma | Print menu: label, return label, order details, pick list, carrier pickup list | done in code (`PrintView` kinds, `shipmentActions.service.print`); proforma skipped (domestic only) (G-019) |
| SH21 | Tools menu: add comment, status history, order items, COD confirmation | Tools: status history, comments; detail Comments tab; Order items | done in code and `shots2/shipments/detail` (G-011) |
| SH22 | Table density: ~47 px rows, 13 px text, one line per cell with ellipsis, links for id/address/shipment number | table rows ~44 px, one line per cell with ellipsis | done for the rows (`shots2/shipments/list`); the header filter row (~85 px with two stacked selects) and the off-screen actions column are new tickets G-102 / G-103 |
| SH23 | Default "last 30 days" date chip on Delivered / Returned / All | Created between chip | done (M2); also on Returns |
| R1 | Returns: tabs In progress / Returned / Completed / Rejected-canceled, toolbar, filter chips, columns | `/returns` with In progress / Returned / Completed / Rejected-canceled (counts), search, date chip, Return menu, columns | done: seen in `shots2/shipments/returns` (columns cut at 1280 px, G-106) |
| R2 | Returns actions: manage return, create reverse shipment, proceed to refund, update sender location, mark as returned, approve / reject return, cancel shipment; print return label / return details | row and bulk approve / reject / complete / reverse shipment in code | partial: no bulk Orders / Notify / Print / Tools toolbar, no return label or return details print on the page (B G-021 done, D G-020) |
| R3 | Return fields: method pickup / drop-off / in-store; type partial / full; approval waiting / approved / waiting return shipment / rejected; customer reason + comment; carrier return reason; return category | frozen enum: method PICKUP/DROPOFF/LOCKER, type RETURN/EXCHANGE, approval PENDING/APPROVED/REJECTED | partial: QBox enums kept on purpose (method PICKUP / DROPOFF / LOCKER, type RETURN / EXCHANGE); "waiting return shipment" derived; partial vs full scope not built (G-022 lead decision) |
| R4 | Delivered row: create return order, get a return-request link to send the customer | `CreateReturnDrawer` from a delivered row; backend `return-link/` | partial: create a return / exchange built; the shareable return-request link has an endpoint but no panel action (B G-023 done, D open) |
| PC1 | Price calculator: form (order search, origin, destination, box, dims, weight, add box, COD) → offers table | `/price-calculator` | done (M2); seen in `shots2/offers/calculator` |
| CS1 | Customer service: Failed delivery orders tab | `/customer-service`: Failed delivery orders with Failed attempts / Needs a look / At a pickup point / All on hold | partial: empty state seen; the table (code) lacks order date, email, phone and the Total row; QBox's try-again / return actions are extra (D, G-030, G-107) |
| CS2 | Customer service: Customer feedback tab | `/customer-service` | skipped: QBox does not collect customer feedback yet; the tab shows an empty state |
| I1 | Sales channels: All / Connected tabs, search, card grid, Explore | `/sales-channels` (catalog grid, connected stores, search, sync health) | done: All channels / Connected channels, search (`shots2/channels/connected`); only Salla and Zid by design |
| I2 | Shipping partners: More connections / Connected, filters, carrier tiles | `/shipping-partners` Connected / More connections, search, country and service-type filters | done: seen in `shots2/oto/shipping-partners`; own-account connections skipped (Q1) |
| I3 | Connected channel row: enable toggle, ⋯ edit credentials / match pickup locations / sync orders / remove; show-active-only | connected stores list | partial: Details / Reconnect / Disconnect seen; no enable toggle, no "sync now" or "match pickup locations" in the panel although `stores/{id}/sync/` and `stores/{id}/locations/` exist (C G-083 done, D open) |
| I4 | Channel detail page: header, about, numbered how-to-connect stepper with video, Connect | catalog card | done: details and connect-steps pages seen (`shots2/channels/details`, `connect-steps`, `shots2/oto/channel-about`) |
| I5 | Partner detail page: available services as cards (service type tag, description) | partner tile with services | done (M4): connected tile with services and ETA |
| I6 | Connected partner row: toggle, Edit, ⋯ city coverage / SLA configuration | — | skipped for toggle / Edit (Q1); city coverage not shown (D, G-085 open, P3) |
| P1 | Dashboard: widgets (number of orders, overview with compare period, processing donuts, distributions, top destinations, carriers, warehouse, channels, payment method) | `/performance/dashboard` + `merchant-shipping/dashboard/` | done: 8 counters, 6 KPIs with change, closed / processing bars, daily and hourly bars, top destinations, carriers, warehouse, channels, payment (`shots2/oto/dashboard`) |
| P1a | Dashboard Manage widgets drawer: search, type filter, drag order, duplicate, show/hide, reset, save | Manage widgets (show / hide, order; kept in this browser) | done: button seen; duplicate skipped; layout is per browser, not per user (G-051) |
| P1b | Dashboard section filters (destination country/city, warehouse, branch, brand, channel, payment method), date presets (today, 7, 14, 30, custom), compare-with range | — | partial: date presets, compare with the previous period (checkbox, not a free range), filters for city / payment / channel only: no destination country, warehouse, branch, brand; no per-section preset (D, G-050 / G-105) |
| P2 | Analysis: tabs Overview, SLA, Delivery company, Shipping accounting, Sales, Receiver details; aging charts | `/performance/analysis`, `analysis/?tab=` | done: six tabs seen (`shots2/oto/analysis`) |
| P2a | Analysis Overview: 3 counters, pickup + delivery aging, pending by carrier (short/medium/long delay), pending shipments table (16 columns) | — | done: counters, pickup and delivery aging, pending by carrier, pending table (10 of OTO's 16 columns) (`shots2/oto/analysis`) |
| P2b | Analysis SLA: avg preparation / pickup / delivery time + success %, three breach charts by date | — | done in code (`SlaTab`); only the Overview and Delivery company tabs have a screenshot |
| P2c | Analysis Delivery company: performance table (12 metrics) + distribution chart | — | done: `shots2/oto/analysis-carrier` |
| P2d | Analysis Shipping accounting: total and average fees, fees and COD collected charts (OTO splits platform vs own rates; QBox has one kind) | — | done in code (`AccountingTab`, no platform vs own split by design); no screenshot |
| P2e | Analysis Sales: order value summary, payment type pie, top 5 cities, monthly average order value | — | done in code (`SalesTab`); no screenshot |
| P2f | Analysis Receiver details: phone lookup → customer summary counters + orders table | `merchant_customers` | done in code (`ReceiversTab`, backend `merchant-customers/lookup/`); no screenshot |
| P3 | Reports: Orders / Shipments tabs, report cards with Generate, files in Data downloads | `/performance/reports` + report catalog | partial: tabs and cards seen (`shots2/oto/reports`); the catalog has 4 reports (shipments, performance, COD, wallet) against OTO's 17 (B G-066, D G-065) |
| P3a | Report generate patterns: date-interval dialog with Export / View, or an inline report page (table, filters, export) | — | partial: Generate downloads CSV / PDF straight away using a page-level date range; no per-report dialog and no in-page "view data" table (B + D, G-066) |

## Settings tab

| # | OTO | QBox | Status |
|---|---|---|---|
| A1 | My profile | Account settings | done: Profile and company (existing) |
| A1a | Profile security: verify email and phone, change password, two-factor, passkey | Account settings | blocked: backend gap (verify email / phone, change password, two-factor); passkey skipped (G-074) |
| A2 | Company (logo, name, verification) | Account settings + Business verification | done (existing) |
| A3 | Brands | — | skipped: QBox merchants ship under one business name |
| A4 | Notification settings (per event, in-app / email toggles; groups order management, shipping management, payments and charges, announcements) | `/settings/notifications` (events × In-app / Email / SMS / WhatsApp, Save / Discard) + `notifications/preferences/` | done: seen in `shots2/oto/notification-settings` (G-069 / G-070); backend lists 20+ events incl. locker and device alerts |
| PY1 | COD wallet (upcoming transfer, balance, withdrawn, bank alert, transactions) | `/settings/cod` three cards + bank alert + stage totals + statements | done: seen in `shots2/oto/cod-wallet` (statements and shipments list instead of OTO's one transactions table; same information) |
| PY2 | (QBox) Wallet transactions and invoices with "Shipping" / "Platform fee" lines | `/settings/wallet`, `wallet/transactions/`, tax invoice lines | done (M3) |
| M1 | Warehouses (table, map, bulk upload, add) | `Pickup locations` page | partial: page exists; hours, serving radius, preparation time are a known backend gap (D, G-072) |
| M2 | Users (name, email, phone, type, status, 2FA) | `Users and roles` (`UsersPage`) | blocked: read-only, one row, banner "inviting teammates opens soon" (`shots2/oto/users`); no team-members API (known gap) |
| M2a | User types: company admin, warehouse user, customer service user, brand manager (fixed, no matrix) | memberships + capabilities | blocked: needs the team-members API (known gap); QBox roles are not editable; brand manager skipped (A3) |
| M3 | Products (+ categories, HS code, barcode, variants) | Store orders show products | skipped: catalogue stays in Salla / Zid |
| M4 | Boxes (saved sizes, default) | `/settings/boxes`, `/merchant-shipping/boxes/` | done (M3); Boxes in Settings and offered in the calculator |
| M5 | Printing templates (invoice + label, template picker, edit settings) | label size in Shipping settings | partial: Printing page with A4 / thermal only; custom templates skipped |
| RS1 | Return portal, customisable pages (tracking, feedback, undelivered attempt, delivery slot) | — | skipped: customer self-service portal is out of scope for this brief |
| C1 | SMS / Email / WhatsApp setup (brand, provider, status, message types with toggle + edit + preview, send test) | `Customer notices` (6 message types, toggle, per-language template, placeholders, phone preview, send test) | partial: seen in `shots2/oto/customer-notices`; email goes out, SMS / WhatsApp wait for a contracted provider (M6) |
| C2 | SMS provider marketplace, connected providers, email accounts, WhatsApp connections and templates | — | skipped: QBox sends customer notices through its own provider |
| D1 | Data uploads / downloads logs (upload shortcut tiles; columns type, failed, success, total, completed, description, result file, status; downloads: name, records, requested, status) | Data uploads / Data downloads tabs + `data-transfers/` | done: downloads table seen (`shots2/oto/data-downloads`: file, date, status, rows, errors, Download, Generate a report); OTO's upload shortcut tiles skipped |
| SA1 | Reason settings (7 reason lists, per language) | — | skipped: fixed reason lists (hold reason list is read from `reason-codes/` in the hold drawer) |
| SA2 | Shipping automation rules + delivery company feasibility | `/settings/shipping-rules` | done (M6); seen in `shots2/oto/shipping-rules` |
| SA3 | Rule status "test mode" and an Automation test dialog (order number + reverse toggle → which rule matches) | rule status Active / Test mode / Off; "Test a shipment" button | done: seen in `shots2/oto/shipping-rules`; test mode in code (`RuleParts.tsx`) |
| SA4 | Rule fallback scenarios: retry next carrier on creation failure, on carrier cancel, reassign if not picked up in time | — | partial: backend fallbacks exist behind a flag (OFF); no toggles in the rule form (B G-080 done, D open) |
| SA5 | Rule condition catalogue (~50 types: order value, items quantity, boxes, payment type, origin/destination geography, store, day of week, creation time window, SKU, tags, short address code…) | delivery method, cities, weight, COD/prepaid, store | partial: backend added more conditions (G-081); the rule form shows delivery method, city, weight, COD, store only in the sample (D G-082) |
| SA6 | Sort rules (drag order) and "orders matched" count per rule | priority field | partial: move up / down arrows seen; no "orders matched" count (D, G-082) |
| API1 | API integrations, connected tokens, API docs, webhooks | `/settings/api-keys` | done: list + create + secret shown once + revoke (`shots2/oto/api-keys`, `api-key-secret`) |
| API2 | Connected tokens list with search | `merchant-api/keys/` | done: key list with prefix, permissions, created, last used, status |
| API3 | Webhooks table + add form (URL, status, method POST/PUT, secret, authorization key, type: order status / shipment error / inventory / new orders / credit transaction, timestamp format) | `/settings/webhooks` + `merchant-api/webhooks/` | done: URL, events, secret hint, last delivery, active toggle, Edit / Test / Delivery log / Delete (`shots2/oto/webhooks`) |
| LG1 | System logs (shipment errors, webhook errors, pickup request logs) | — | open: no logs page in the panel; backend G-089 read endpoints exist for shipments only (P3) |
| LG2 | Integration logs (store update success / error) | sync health on sales channels | partial: sync health on Sales channels exists; no store update log page (C G-095) |
| LG3 | Notification logs (SMS / email sent, provider response) | — | open: no notification log page (P3) |

## Devices (QBox only)

| # | Item | Status |
|---|---|---|
| L1 | (QBox only) Lockers inventory, deliver to my locker, pickup code, expiry: `/lockers`, shipment detail | done (M6): delivery method from the Salla checkout option; send to locker reserves the door (the QBox locker has one door: one order at a time); signed QL1 DROP-OFF / PICKUP / RETRIEVE codes (bound, single use, 72 h pickup with reminders, uncollected returns to the merchant, revoked on cancel and re-issue); scan audit, lockout, tamper and reuse incidents; pickup page `/pickup/<code>/`; Salla push-back (in locker = delivering, collected = delivered). Device side: contract addendum `contracts/api/locker-device-v2-addendum-merchant-lockers.md` (firmware not started). Customer SMS/WhatsApp: provider interface, `log` until a provider is contracted (email is sent) |
| DV1 | Devices list and detail (online, last seen, firmware, network, compartments, alerts, site; telemetry, cameras, commands) `/devices` | done: `shots/devices/list` and six detail tabs (these shots use the pre-merge sidebar) |
| DV2 | Locker delivery shown in offers and filters the OTO way (service tag "locker", delivery method "pickup by customer from a locker", in-transit "at locker" badge) | partial: locker service tag and "pickup from a locker" delivery method exist in code (`OffersTable`, `labels.ts`); no delivery-method filter in the offers table (B G-091 done, D G-024) |
| DV3 | Locker scan log and compartments use the shared list conventions (filters, export, pager, density) | partial: scan log seen (`shots2/m6/lockers-scan-log`); no filters, pager or export (E, G-092) |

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
