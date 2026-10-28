# OTO → QBox gap tickets

Round 2 (2026-10-28, agent A): every ticket has a **Status (round 2)** line (done / partial / open) from the code on `feature/oto-parity` and the screenshots; new tickets G-101 and up are at the end. Round 1 written 2026-10-28 by agent A from the full OTO pass (`NOTES.md`), the tracker (`PARITY.md`) and the QBox screenshots `screens/m1…m6`.
One ticket per gap. **Owner**: B shipping backend, C channels + developer APIs, D merchant panel, E devices. **Priority**: P1 core order flow, P2 page parity, P3 polish.
"OTO" describes structure in our own words; "QBox must" is the work. API shapes stay as frozen in `docs/oto-parity/STREAMS.md` §4; a ticket that needs a shape change says so and goes to the lead first.
Not in scope (skipped on purpose, see PARITY Q1–Q3): own-rate carrier accounts, the carrier and channel marketplaces beyond Salla/Zid, brands, products, return portal, customisable pages, SMS provider marketplace, Turkish.

## Shipments list (core)

**G-001 · Shipments · table density** · D · P1
**Status (round 2): done: rows ~44 px, one line per cell with ellipsis (`shots2/shipments/list`); layout side effects in G-102 / G-103**
OTO: rows ~47 px, 13 px text, every cell one line with ellipsis (full value in a tooltip), id / address / shipment number as links, status pill ~30 px, carrier as a small logo + truncated account; the table scrolls horizontally inside its card.
QBox now (m5 toolbar): rows ~100 px, recipient name and address wrap over 3–4 lines, 7 columns.
QBox must: single-line cells with truncation + title tooltip, row height ≤ 48 px at desktop, 13 px body text in the table, keep the phone card layout below 768 px; move recipient city/district into its own column instead of a second line.

**G-002 · Shipments · per-tab default columns** · D · P1
**Status (round 2): done: `TAB_COLUMNS` per tab, choice kept per tab in local storage (`labels.ts`, `ShipmentsPage.tsx`)**
OTO: each tab has its own default columns (pending: order id, order date, pickup location, customer, status, address, destination city, order value, payment method, Ship now, ⋯; awaiting pickup adds pickup/drop-off method, shipment number, carrier, shipment created; currently shipping: pickup date, delivery method, tracking; on hold: on-hold reason + comment; delivered: delivery date, driver note; returned: return reasons, return date, return status; canceled: cancel reason + comment; all: everything incl. shipping amount and reverse shipment).
QBox now: one column set for every tab (shipment, recipient, status, tracking, COD, total, created).
QBox must: a column preset per tab key (`pending`, `awaiting_pickup`, `in_transit`, `on_hold`, `delivered`, `returned`, `canceled`, `all`) using the row fields of G-003/G-004; keep the user's column chooser choice per tab in local storage. Brand column skipped.

**G-003 · Shipments API · row fields for the list and column chooser** · B · P1
**Status (round 2): done: row fields in `shipping/services/row_extras.py` and used by the columns (order date, pickup location, city, value, payment, methods, dates)**
OTO: list rows carry order date, pickup location, destination city/district, order value, payment method label, COD amount, shipment number, carrier, tracking, pickup/drop-off method, delivery method, shipment created / pickup / delivery dates, boxes count, total weight, package size, SKUs, quantities, customer phone/email, short address code, tax, discount, subtotal, label printed flag, preparation time.
QBox must: add to `merchant-shipping/shipments/` rows (additive): `order_date`, `pickup_location {id,name}`, `destination_city`, `destination_district`, `order_value_halalas`, `payment_method` + `payment_label` (STREAMS §3), `cod_amount_halalas`, `pickup_method`, `delivery_method`, `booked_at`, `picked_up_at`, `delivered_at`, `parcel {weight_g, l, w, h, boxes}`, `items_count`, `skus`, `label_printed`, `short_address_code`. Money in halalas. Add the new fields to OpenAPI and the endpoint snapshot.

**G-004 · Shipments API · reason and note fields per tab** · B · P2
**Status (round 2): done: `hold`, `cancel`, driver note and return summary on rows; columns exist for each tab**
OTO: on-hold rows show hold reason + comment; canceled rows show cancel reason + comment; delivered rows show the driver's delivery note; returned rows show carrier return reason, customer return reason/comment, return category, return date.
QBox must: expose `hold {reason_code, reason_text, comment}`, `cancel {reason_code, reason_text, comment}`, `driver_note`, `return_summary {carrier_reason, customer_reason, category, returned_at}` on rows (null when not applicable). Reason codes from fixed lists (see G-078).

**G-005 · Shipments · missing filter fields** · D · P2
**Status (round 2): partial: status, dates, pickup, city, payment, carrier, value min / max seen; no delivery-method, shipping-amount or picked-up / delivered date filters**
OTO: per-column filters include payment method (multi), destination city (multi), pickup location (multi), carrier (multi), delivery method (multi: doorstep, branch pickup, locker pickup, store pickup), order value min/max, shipping amount min/max, shipment number, tracking, pickup date and delivery date ranges; multi-selects have search + select all.
QBox now: status, created dates, store, source, COD, free-text search (one panel; keep the panel, decided in M2).
QBox must: add those fields to the Filters panel and chips; multi-selects with search + select all. Needs B to accept the query params (`payment_method`, `destination_city`, `pickup_location`, `carrier`, `delivery_method`, `order_value_min/max`, `shipping_min/max`, `picked_up_from/to`, `delivered_from/to`) — B adds them with G-003.

**G-006 · Shipments · column chooser contents** · D · P2
**Status (round 2): partial: searchable list with Reset, but 25 columns against OTO's ~45 (no phone, email, short address, district, boxes, weight, SKUs, tax, discount, refs)**
OTO: searchable checkbox list (~45 columns) with Reset columns.
QBox must: searchable list over every G-003 field, Reset to the tab preset, persisted per tab.

**G-007 · Shipments · row ⋯ menu per tab** · D · P1
**Status (round 2): done: `RowMenu` from `allowed_actions`, groups Orders / Return / Print / Notify / Tools, Cancel last in red; flat labels instead of fly-outs**
OTO: pending rows: edit, view, create shipment ›, orders › (update sender location, put on hold, mark as delivered, synchronise, split, bulk update), notify ›, print › (order details, pick list), tools › (comment, status history, order items, COD confirmation), cancel order (red, last). Awaiting pickup: view, orders › (mark picked up, mark delivered, check status), print › (label, return label, order details with label, carrier pickup list, order details, pick list, proforma), tools ›, cancel shipment. Delivered: view, return › (create reverse shipment, create return order), orders › (mark returned, get a return-request link), notify, print, tools.
QBox must: build the row menu from the row's status (allowed actions list from B, G-008) with fly-out submenus on desktop and a grouped sheet on phones; destructive item last in red; disabled items with a reason tooltip instead of hiding when the action exists but is not allowed now.

**G-008 · Shipments API · order actions** · B · P1
**Status (round 2): done: hold / release / pickup-location / sync / refresh-tracking / events / comments / bulk-action routes in `merchant_urls.py`; split and manual mark delivered skipped**
OTO: put on hold / release, update sender (pickup) location, synchronise with the store, split an order into two shipments, bulk update fields, mark as picked up / delivered / returned (manual, for own-delivery cases), check status now (pull tracking).
QBox must: `allowed_actions: [...]` on each row; endpoints (all scoped, permissioned, audited, idempotent): `POST shipments/{id}/hold/` and `/release/` (reason_code, comment), `PATCH shipments/{id}/` for pickup location (only before booking), `POST shipments/{id}/sync/` (re-pull from the channel through the existing queue), `POST shipments/{id}/refresh-tracking/` (rate-limited), bulk variants taking `ids[]`. Manual mark-delivered/returned: only for shipments not booked with a QBox carrier, behind a setting OFF by default. Split order: skipped unless the lead says otherwise (QBox: one parcel per shipment).

**G-009 · Shipments · bulk menus contents** · D · P1
**Status (round 2): done in code: bulk menus list each item with "n of N" and run on the allowed rows; the `orders-menu` screenshot shows only Ship / Export / Cancel because its sample row is a draft**
OTO: the bulk Orders / Notify / Print / Tools menus carry the same items as the row menu for every selected row.
QBox now (m5 orders menu): Orders = Ship, Export the selected, Cancel.
QBox must: Orders: put on hold, release, change pickup location, sync with store, refresh tracking, cancel; Print: labels, return labels, order details sheet, pick list, carrier pickup list (G-019); Tools: add comment, status history, items; Notify (SMS / WhatsApp / email via G-075). Items disabled when any selected row does not allow them, with a count ("3 of 5 can be put on hold").

**G-010 · Shipments · order detail sections** · D · P1
**Status (round 2): done: five tabs on the detail page (`shots2/shipments/detail`); side sheet from the list not built (full page only)**
OTO: view-order modal with tabs receiver details / order details (order number, date, payment method, value, warehouse, invoice number, products table with SKU, unit price, qty, tax, total incl. VAT; boxes count + total weight) / shipping details (carrier, shipment id, delivery slot, status, tracking URL with copy) / status history (strip: origin → destination, time in transit, payment method; table: date, carrier, shipment id, description, location, status) / comments; Print.
QBox must: shipment detail with the same five sections (tabs on desktop, stacked on phone), deep-linkable (`?tab=`), opening as a side sheet from the list and as a full page by URL; time-in-transit computed from picked_up_at.

**G-011 · Shipments API · history, comments, items** · B · P1
**Status (round 2): done: `events/`, `comments/`, `comments/` feed routes; items table with SKU, price, VAT in `ShipmentDetailSections.tsx`**
OTO: status history events have a description and a location; orders have threaded internal comments; order items list per order.
QBox must: `GET shipments/{id}/events/` → `[{at, status, carrier_status_label, description, location, source}]`; `GET/POST shipments/{id}/comments/` → `{id, author, body, created_at}` (merchant-internal, audited, never sent to customers); items from the store order (`items: [{name, sku, qty, unit_price_halalas, tax_halalas, total_halalas, image_url}]`) on the detail.

**G-012 · Shipments · add order form fields** · D · P1
**Status (round 2): partial: two-step form with short address, district, street, building, secondary number, postal code, saved customer; no fill-from-map, no phone-country picker, step 2 not in a screenshot**
OTO: two-step add order: receiver (first/last name with saved-contact search, phone with country picker, email; country, short national address code, full address line, fill from map, building no, street, secondary number, city, district derived, ZIP) → order (number, date, payment method, value, warehouse, invoice number, products, boxes count, total weight).
QBox must: New shipment form with these fields, saved-recipient search (from `merchant_customers`), short address code field (validates 4 letters + 4 digits), district derived from city when possible; keep it a two-step modal on desktop and a full-screen sheet on phones. Needs B G-003 fields on create.

**G-013 · Top bar · create shipment wizard** · D · P2
**Status (round 2): partial: asking for prices no longer saves the parcel (`ShipDialog` keeps unsaved edits); the top-bar button still opens the two-step form, not a 3-step wizard ending on the offers**
OTO: top-bar Create Shipment opens a full page with a 3-step stepper (address details → shipment details → shipping rates) ending in the offers table; sender location select with a "different address" toggle.
QBox must: the top-bar button opens one flow that ends on the offers table (reuse the add order steps + `OffersTable`), with the sender location choice; no parcel is saved until the merchant presses Save or Ship (OTO saves on "show prices": do not copy that). Ship dialog keeps its Edit link.

**G-014 · Upload and data transfers backend** · B · P2
**Status (round 2): partial: backend xlsx import and `data-transfers/` done; the panel import takes CSV only, no description, no Salla-export variant**
OTO: upload accepts xlsx/xls (one file, 100 MB) with a template link and an optional note; a second entry takes a raw Salla order export; each upload is logged with failed / success / total counts, a result file and a status.
QBox must: accept xlsx in the existing import (CSV stays), optional `description`, Salla-export column mapping (C to confirm the export columns), and serve `GET merchant-shipping/data-transfers/?kind=upload|download` (STREAMS §4) with `result_file_url` (errors per row). Size limit and row limit documented; parsing off the request thread.

**G-015 · Shipments · map view polish** · D · P3
**Status (round 2): open: map and List / Map toggle exist, no clusters or scan-this-area (known gap)**
OTO: clustered count bubbles, address search on the map, "scan this area", locate me, date-range menu, List view toggle in the same header slot.
QBox must: clusters + scan-this-area + date range; keep List/Map as one toggle.

**G-016 · Shipments API · carrier sub-status** · B · P2
**Status (round 2): done: `carrier_status` on rows**
OTO: ~40 status pills, one per carrier event (collected, departed terminal, arrived destination terminal, out for delivery, undelivered attempt, held for pickup, reverse legs …), filterable per tab.
QBox must: keep the frozen status enum and tab mapping; add `carrier_status {code, label}` from the latest tracking event on rows, and `meta.status_options` per tab (codes present in the merchant's data) for the filter. No change to `TABS`.

**G-017 · Shipments · sub-status pills and filter** · D · P2
**Status (round 2): done: carrier sub-status select in the Status header (`shots2/shipments/list`)**
QBox must: show the carrier sub-status label inside the pill (tone from the frozen status), and offer it in the Status filter as a second level under each status.

**G-018 · All lists · two empty-state kinds** · D · P3
**Status (round 2): partial: empty states seen on shipments, customer service, devices; the filtered-empty variant is not distinct everywhere**
OTO: "nothing here yet" (illustration + primary action such as Add order) vs "no results for these filters" (hint to clear filters).
QBox must: the shared table shows the right kind based on whether filters are active.

**G-019 · Print documents** · B · P2
**Status (round 2): done: `print/` accepts label, return_label, order_sheet, pick_list, pickup_manifest; panel print items in the row and bulk menus**
OTO print set: shipping label, return label, order details with label, carrier pickup list (manifest), order details sheet, pick list PDF, international proforma.
QBox must: `POST merchant-shipping/print/` (`kind`: `label`, `return_label`, `order_sheet`, `pick_list`, `pickup_manifest`; `ids[]`) returning one PDF (A4 or thermal per the merchant's setting); proforma skipped (domestic only).

**G-024 · Offers table filters and tags** · D · P2
**Status (round 2): partial: service tag and non-bookable reason in `OffersTable`; no pickup-method, delivery-method or price filters (courier select and Cheapest / Fastest only)**
OTO: filters on pickup/drop-off method, delivery method, price min/max as well as courier; service tags (express, locker, pickup-drop-off point, heavy & bulky, same day); a disabled "verify" state when an account needs verification.
QBox must: add method and price filters to `OffersTable`, show the service tag from the quote, show a locker tag and "collect from locker" delivery method for QBox locker services (with G-091); a non-bookable offer shows the reason instead of Select.

**G-025 · Ship dialog · summary bar** · D · P3
**Status (round 2): partial: chargeable weight with an info icon seen in the summary bar (`shots2/offers/ship-dialog`); origin and payment method missing**
OTO: summary bar shows order id, origin, destination, payment method and chargeable weight with an info tooltip explaining volumetric weight.
QBox must: add origin, payment method and chargeable weight (with the tooltip) to the summary bar.

## Returns

**G-020 · Returns page** · D · P2
**Status (round 2): done: `/returns` with four tabs, counts, columns, date chip, search, Return menu, bulk approve / reject (`shots2/shipments/returns`); no bulk Orders / Notify / Print / Tools**
OTO: tabs In progress / Returned / Completed / Rejected-canceled; default 30-day request-date chip; toolbar Return / Orders / Notify / Print / Tools; in-progress columns order id, customer, request date, status, return to, shipment number, carrier, return method, return type, customer reason, approval; other tabs add return date and drop approval.
QBox must: `/shipments/returns` with these tabs (STREAMS return tabs), columns and filters (status, return method, return type, approval), built on the shared list; approve / reject from the row and in bulk.

**G-021 · Returns API and actions** · B · P2
**Status (round 2): done: `returns/`, approve, reject, complete, reverse-shipment routes; row actions in `ReturnsPage.tsx`**
OTO actions: manage return, create reverse shipment, proceed to refund, update sender location, mark as returned, approve, reject, cancel shipment; print return label and return details.
QBox must: STREAMS endpoints (`returns/`, `approve|reject/`) plus `POST returns/{id}/reverse-shipment/` (books through the same offers + wallet path, Idempotency-Key), `POST returns/{id}/complete/` (refund or restock closed; refund to the store is out of scope, record only), `meta.counts` per tab.

**G-022 · Returns · enum mismatch (lead decision)** · B · P2
**Status (round 2): open: lead decision; QBox keeps PICKUP / DROPOFF / LOCKER and RETURN / EXCHANGE, "waiting return shipment" is derived, partial vs full scope not built**
OTO: return method pickup / drop-off / **in-store**; return type **partial / full**; approval **waiting approval / approved / waiting return shipment / rejected**.
STREAMS (frozen): method PICKUP / DROPOFF / LOCKER; type RETURN / EXCHANGE; approval PENDING / APPROVED / REJECTED.
QBox must: lead decides; proposal: keep the frozen values, add `scope: FULL|PARTIAL` (items subset) and derive "waiting return shipment" as approved + no reverse shipment yet; LOCKER stays (QBox-only). No change without the lead.

**G-023 · Returns · create from a delivered shipment, request link** · B · P2
**Status (round 2): partial: `return-link/` endpoint exists; no panel action to copy or send the link**
OTO: a delivered row offers "create return order", "create reverse shipment" and a shareable return-request link for the customer.
QBox must: `POST merchant-shipping/returns/` from a delivered shipment (exists in STREAMS) + `POST shipments/{id}/return-link/` → a signed, expiring customer link (single use, no order data in the URL) that opens a minimal return request page; the portal itself stays skipped, the link is optional behind a setting OFF.

## Customer service, home, top bar

**G-030 · Customer service · failed delivery columns** · D · P3
**Status (round 2): partial: table has order, status, customer, address, value, shipment, carrier, pickup; missing order date, email, phone and the Total row**
OTO: columns order id, order date, status, customer name, email, phone, address, order value, shipment number, carrier, pickup location code; a Total row; default 30-day chip; no row actions.
QBox must: add the missing columns and the total row; keep QBox's try-again / return actions (better than OTO).

**G-040 · Communication center page** · D · P2
**Status (round 2): done: bell with unread count and panel, `/notifications` with three tabs and All / Unread / Read (`shots2/oto/notifications-center`)**
OTO: bell opens a page with tabs notifications (unread badge) / announcements / order comments; all / read / unread filter; list + detail split; new order comment button.
QBox must: bell with unread count (`meta.unread_count`) opening a drawer of the latest 10 + "see all" to `/notifications` with those tabs and filter; opening an item marks it read (explicit, not on hover); phone = list then detail.

**G-041 · Notifications API · announcements and order comments feed** · B · P2
**Status (round 2): done: `notifications/?tab=alerts|announcements`, `read/`, `read-all/`, comment feed**
QBox must: `GET notifications/?tab=alerts|announcements|comments&state=all|read|unread`, `POST notifications/{id}/read/`, `POST notifications/read-all/`; announcements are platform posts (admin-authored); comments feed lists G-011 comments across shipments.

**G-042 · Command palette · grouped results** · D · P2
**Status (round 2): partial: groups Pages / Actions / Reports / Carriers / Shipments with breadcrumb hints and history / label deep links; no cancel or return deep actions, no sales-channel results**
OTO: result groups with headings (pages, shipping partners, reports, actions, sales channels), a breadcrumb path under each result, deep actions (print label, cancel, reverse shipment, check status), Clear button.
QBox must: group headings, breadcrumb line per result from the navigation tree, actions for print label / cancel / create return / refresh tracking on a found shipment, reports results once G-065 exists.

**G-045 · Home · needs-action groups** · B · P3
**Status (round 2): open: panel and backend still list single shipments; no problem groups**
OTO: the panel lists problem groups (for example delayed pickups) with a count, one hint and a link to the filtered list, not single orders.
QBox must: `/attention/` returns `groups: [{kind, count, hint_key, filter}]` (failed booking, needs a fix, delayed pickup, failed delivery attempt, uncollected at locker) next to the current items; D shows groups first.

## Performance

**G-050 · Dashboard page** · D · P2
**Status (round 2): partial: seen in `shots2/oto/dashboard`; filters cover city, payment, channel only (no country, warehouse, branch, brand); no per-section preset**
OTO: sections number of orders (8 counters), overview (6 KPIs with change ↑/↓ and %), closed and processing donuts, processing half-donuts (pending preparation / pickup / delivery with sub-status legends), daily and hourly distribution bars, top destinations, carriers, warehouse, channels, payment method; each section has a Filters popover (destination country/city, warehouse, branch, brand, channel, payment method) and a date preset (today, 7, 14, 30 days, custom); overview has a compare-with range.
QBox must: `/performance/dashboard` from `merchant-shipping/dashboard/` (STREAMS), with section filters and presets, compare range on the overview, skeleton loaders per widget, empty state per widget, money in SAR from halalas.

**G-051 · Dashboard · manage widgets** · D · P3
**Status (round 2): done: show / hide and order kept per browser; duplicate skipped**
OTO: drawer with search, type filter, drag to reorder, duplicate, show/hide, reset, cancel/save.
QBox must: show/hide + reorder stored per user (local storage first; server prefs later), reset; duplicate skipped.

**G-053 · Dashboard API · filters** · B · P2
**Status (round 2): done: `dashboard/` takes destination_city, payment_method, channel**
QBox must: `dashboard/` accepts `destination_city`, `payment_method`, `channel` besides the STREAMS params; processing breakdown includes sub-status counts per half-donut.

**G-055 · Analysis · Overview tab** · D · P2
**Status (round 2): done: seen in `shots2/oto/analysis` (pending table 10 columns)**
OTO: 3 counters with View; pickup aging and delivery aging bars (1–7 days, 1–4+ weeks); pending by carrier grouped bars (short/medium/long delay); pending shipments table (carrier, delay type, pending days, ids, flow forward/reverse, origin/destination, created, pickup date, status, attempts).
QBox must: build it on `analysis/?tab=overview` (buckets as STREAMS) and the shared table.

**G-056 · Analysis · SLA tab** · D · P2
**Status (round 2): done in code (`SlaTab`); no screenshot**
OTO: average preparation / pickup / delivery time with SLA success % bars; three breach charts by date.
QBox must: same three cards and charts from `analysis/?tab=sla`.

**G-057 · Analysis · Delivery company tab** · D · P2
**Status (round 2): done: `shots2/oto/analysis-carrier`**
OTO: table (carrier, contract type, shipments, allocation %, pickup rate, picked up, delivered, delivery rate, avg pickup time, avg delivery time, returned, return rate) + distribution bars.
QBox must: same table (contract type = "QBox") and chart from `analysis/?tab=carrier`.

**G-058 · Analysis · Shipping accounting tab** · D · P2
**Status (round 2): done in code (`AccountingTab`); no screenshot**
OTO: total and average shipping fee (split platform vs own rates), fees chart, COD collected chart.
QBox must: total / average shipping fee, platform fee, VAT, COD collected and remitted, from `analysis/?tab=accounting` (no own-rate split, Q1).

**G-059 · Analysis · Sales tab** · D · P2
**Status (round 2): done in code (`SalesTab`); no screenshot**
OTO: order value summary (received, processing, delivered, returned, canceled), payment type pie, top 5 cities, monthly average order value.
QBox must: same from `analysis/?tab=sales`.

**G-060 · Analysis · Receiver details tab** · D · P2
**Status (round 2): done in code (`ReceiversTab`); no screenshot**
OTO: phone lookup → five counters and the customer's orders table.
QBox must: phone search (country picker) → summary + shipments table; uses G-062.

**G-061 · Analysis API · all tabs** · B · P2
**Status (round 2): done: `analysis/?tab=` (overview, sla, carrier, accounting, sales, receivers)**
QBox must: `analysis/?tab=overview|sla|carrier|accounting|sales` per STREAMS with: SLA definitions (preparation = order received → booked; pickup = booked → picked up; delivery = picked up → delivered; targets per carrier service, documented); delay classes short/medium/long with fixed day thresholds; pending table rows with `delay_type`, `pending_days`, `flow`, `attempts`.

**G-062 · Receiver lookup API** · C · P2
**Status (round 2): done: `merchant-customers/lookup/`**
QBox must: `GET merchant-customers/lookup/?phone=` (E.164, merchant-scoped, throttled, audited) → `{counts: {total, processing, delivered, returned, canceled}, shipments: [...]}`; no lookup across merchants.

**G-065 · Reports page** · D · P2
**Status (round 2): done: page with Orders / Shipments tabs and cards (`shots2/oto/reports`)**
OTO: tabs Orders / Shipments, 2-column card grid, Generate per card.
QBox must: `/performance/reports` from the catalog (`reports/`), cards grouped by `group`; Generate opens G-066's dialog or report page; links to Data downloads.

**G-066 · Reports API · catalog and two generate patterns** · B · P2
**Status (round 2): partial: catalog has 4 reports (see G-108) and one mode (export); Generate downloads straight away, no "view data" table**
OTO: (a) dialog asking a date interval with Export (file) or View (table); (b) a report page with a filtered table (SLA breaches, paid COD). Orders reports: status logs, daily stats, time stats, SLA breaches, sales by SKU, orders by product, return items, re-sent orders. Shipments reports: paid COD, carrier by city, shipment status, failed delivery, pickup/delivery, delivery attempts, SLA compliance.
QBox must: catalog entries with `params: [{name, type, required}]` and `modes: ["export","view"]`; export runs async and lands in data downloads (G-014); view returns paged rows. Start with: shipment status log, daily stats, SLA breaches, COD paid, failed delivery, carrier by city, returns. Customer feedback and heat map skipped.

## Settings

**G-069 · Notification preferences API · event list** · B · P2
**Status (round 2): done: `notifications/preferences/` with 20+ events in six groups and four channels**
OTO events (grouped): orders (new, needs confirmation, missing information, on hold, returned, delivered, return requested), shipping (drop-off reminder, shipment created, creation failed, return in progress, held for pickup, SLA breach, pickup delay), payments (COD payment, surcharge, low balance), announcements; channels in-app + email.
QBox must: `notifications/preferences/` (STREAMS) with these events mapped to QBox events plus QBox-only (locker uncollected, locker incident, device offline (E)); defaults ON for in-app, email per event.

**G-070 · Notification settings page** · D · P2
**Status (round 2): done: `shots2/oto/notification-settings`**
QBox must: `/settings/notifications` grouped list, each event with title, one-line description and channel toggles, sticky Save, unsaved-change guard.

**G-071 · COD wallet layout** · D · P3
**Status (round 2): done: three cards, bank alert, stage totals, statements (`shots2/oto/cod-wallet`)**
OTO: three cards (upcoming transfer + expected date, current balance, withdrawn), bank-details-missing alert with an update link, transactions table (date, report id, type, transferred, remaining, requested, report period, description, status).
QBox must: restyle `/shipments/cod` header into those three cards and add the bank-details alert; table columns aligned.

**G-072 · Warehouses · columns and add form** · D · P3
**Status (round 2): open: known backend gap (hours, radius, preparation time)**
OTO: columns include operational hours (pill), serving radius km, preparation time, status; add is a 3-step modal (location → contact → working hours).
QBox must: show hours / radius / preparation time if held; split the add form into three steps.

**G-074 · Profile security** · D · P3
**Status (round 2): open: known backend gap (verify email / phone, change password, 2FA)**
OTO: verify email and mobile (with warnings while unverified), change password, two-factor, passkey.
QBox must: unverified warnings + verify actions, 2FA entry point; passkey skipped.

**G-075 · Customer notices backend** · B · P2
**Status (round 2): done: `customer-notices/` and `customer-notices/test/`**
OTO: per brand: provider, active status, message types (in transit, rate delivery, failed attempt, verify address, order confirmation, delivery slot confirmation, rescheduled) each with an on/off toggle and an editable template; send test.
QBox must: message-type settings per merchant (`enabled`, `template` with allowed placeholders, language) for in transit, out for delivery, failed attempt, in locker (pickup code), delivered, plus a send-test endpoint (to the merchant's own verified phone/email only); provider stays the M6 interface (log until contracted).

**G-076 · Customer notices page** · D · P2
**Status (round 2): done: `shots2/oto/customer-notices`**
QBox must: Settings › Communication: channel tabs (SMS / WhatsApp / email), message types with toggle, edit template (placeholders list), phone preview, send test, Save.

**G-077 · Data center page** · D · P2
**Status (round 2): done: Data uploads / downloads tabs (`shots2/oto/data-downloads`, `data-uploads`)**
OTO: uploads page with shortcut tiles and a log table (type, failed, success, total, completed, description, result file, status); downloads table (name, records, requested, status).
QBox must: Settings › Data with Uploads / Downloads tabs from `data-transfers/`, download links for result and export files.

**G-078 · Reason codes on rows** · B · P3
**Status (round 2): done: `reason-codes/`, used by the hold drawer**
OTO: merchant-editable reason lists (hold, cancel, return, failed delivery, undelivered attempt …).
QBox must: fixed reason code lists (EN/AR labels) for hold, cancel, customer return and failed delivery, used by G-004 and G-008; editing stays skipped (SA1).

**G-079 · Shipping rules · test mode and dry run** · B · P2
**Status (round 2): done: rule status Test mode and `shipping-rules/test/`; "Test a shipment" button seen**
OTO: rule status active / test mode / inactive; Automation test (order number + reverse toggle) shows which rule would match.
QBox must: rule `status: ACTIVE|TEST|INACTIVE` (TEST = evaluate and log the match on the draft, never act), `POST shipping-rules/test/` `{shipment_id, reverse}` → `{matched_rule, trace: [{rule, matched, failed_condition}]}`.

**G-080 · Shipping rules · fallback scenarios** · B · P2
**Status (round 2): partial: backend fallbacks behind a flag (OFF); no toggles in the rule form**
OTO: per rule: retry with the next carrier if creation fails; retry if the carrier cancels; reassign if not picked up in time.
QBox must: per-rule fallback flags; only effective with auto-ship ON (both flags OFF today); retries go through the queue, never double-charge (wallet hold released before rebooking), audited.

**G-081 · Shipping rules · more conditions** · B · P2
**Status (round 2): done in backend; panel form lists fewer conditions (see G-082)**
OTO: ~50 condition types with operators (less / greater, in / not in, yes / no).
QBox must: add order value, items count, payment method, destination district, day of week, creation time window, SKU contains, has short address code; operators per type; existing conditions keep working.

**G-082 · Shipping rules page** · D · P2
**Status (round 2): partial: status chip, test button and sort arrows seen; no "orders matched" count, fallbacks, or the new condition types in the form**
QBox must: status select with test mode, "test a shipment" dialog showing the trace, new condition types in the IF-rows editor, drag to sort, matched count per rule.

**G-083 · Sales channels · connected store actions** · C · P2
**Status (round 2): partial: `stores/{id}/sync/` and `stores/{id}/locations/` exist; panel connected cards show Details / Reconnect / Disconnect only**
OTO: per connected store: enable toggle, edit credentials, match pickup locations (store location → warehouse), sync orders now, remove; show-active-only filter.
QBox must: `POST integrations/stores/{id}/sync/` (queued, rate-limited), store-location ↔ warehouse mapping endpoint, pause/resume (store-write flag rules apply); D adds the menu.

**G-084 · Sales channels · channel detail page** · D · P3
**Status (round 2): done: details and connect-steps pages seen**
OTO: channel page with header, about, numbered how-to-connect steps (app link, plan note, video), Connect top-right.
QBox must: Salla and Zid detail pages with the steps (QBox wording), Connect.

**G-085 · Shipping partners · city coverage view** · D · P3
**Status (round 2): open: no city coverage view**
OTO: connected partner ⋯ shows city coverage and SLA configuration.
QBox must: read-only coverage list (cities served per service) and SLA days on the partner card; no edit (Q1).

**G-086 · Status pills · icon + label** · D · P3
**Status (round 2): done: tone icon in the pill (`TONE_ICON`)**
OTO pills carry an icon per stage.
QBox must: add a 14 px icon per status tone to the shared pill.

**G-087 · API keys page** · D · P2
**Status (round 2): done: `shots2/oto/api-keys`, secret shown once**
OTO: API page (about, highlights, FAQ, connect) and a connected tokens list.
QBox must: `/settings/api-keys` list (name, prefix, scopes, created, last used, revoked), create dialog showing the secret once with copy, revoke with confirm; docs link.

**G-088 · Access-restricted state** · D · P3
**Status (round 2): done in code (`RestrictedState.tsx`); not in a screenshot**
QBox must: a shared "not available for your role or plan" page (illustration, title, reason, back home) used by route guards instead of a blank page.

**G-089 · Logs pages (shipping side)** · B · P3
**Status (round 2): open: no logs endpoints or pages for shipment errors or notification logs**
OTO: system logs (shipment creation errors, pickup request logs), notification logs (SMS/email sent with provider response).
QBox must: merchant-scoped read endpoints over existing booking errors and customer-notice log rows (no secrets, no full message bodies with personal data beyond what the merchant already sees); D adds Settings › Logs later.

**G-094 · Developer API backend · keys and webhook event types** · C · P2
**Status (round 2): done: `merchant-api/keys/`, `webhooks/`, `webhooks/events/`, test, deliveries**
OTO webhook form: URL, status, method POST/PUT, secret key, authorization key (sent as a header), type (order status, shipment error, inventory, new orders, credit transaction), timestamp format.
QBox must: STREAMS `merchant-api/keys/` and `webhooks/`; events at least `shipment.status_changed`, `shipment.booking_failed`, `order.created`, `wallet.transaction`; HMAC signature with the secret; optional custom auth header; POST only (PUT skipped); ISO-8601 timestamps; test send and delivery log (STREAMS).

**G-095 · Webhook and integration error logs** · C · P3
**Status (round 2): partial: webhook deliveries endpoint exists; no store push-back result log**
OTO: webhook error logs and store update success / error logs.
QBox must: expose webhook deliveries (exists in STREAMS) and store push-back results per order (success / error, time, type) for the logs page.

**G-096 · Webhooks page** · D · P2
**Status (round 2): done: `shots2/oto/webhooks`**
QBox must: table (URL, events, active, secret hint, last delivery status) + add/edit dialog + test + deliveries drawer; empty state with Add webhook.

## Devices (QBox only)

**G-090 · Devices section** · E · P2
**Status (round 2): done: `/devices` list and detail with six tabs (`shots/devices`)**
OTO: none (QBox-only, PARITY Q3).
QBox must: `/devices` list (online dot, name, model, site, last seen, firmware, signal, compartments free/total, open alerts) and detail (latest telemetry, cameras with live view, alerts, recent commands, remote open for owners) per `contracts/mqtt/device-control-plane-v2.md` §9 and STREAMS §4 E; use the shared list conventions (G-001 density, chips, pager).

**G-091 · Locker delivery in offers and filters** · B · P2
**Status (round 2): partial: backend tag and `LOCKER_PICKUP` done; no delivery-method filter in the offers table (G-024)**
OTO: lockers appear as a service tag in offers and as "pickup by customer (locker)" in the delivery-method filter.
QBox must: quotes for QBox locker delivery carry `service_tag: "locker"` and `delivery_method: "LOCKER_PICKUP"`; rows expose `delivery_method` so the in-transit filter can offer it (with G-003).

**G-092 · Locker pages · list conventions** · E · P3
**Status (round 2): open: scan log has no filters, pager or export (`shots2/m6/lockers-scan-log`)**
QBox now (m6 scan log): 5-column table inside the locker card, no filters, no pager.
QBox must: scan log with result / code type / date filters, pager and export, using the shared list density; compartments view keeps its grid.

## Round 2: new gaps from the screenshots (G-1xx)

Found by comparing `scratchpad/shots2` and `shots/devices` side by side with `NOTES.md` (1280 px desktop, 360 px phone, AR). Backend gaps already known (team-members API, warehouse hours / radius / preparation time, account security, map clusters) are not repeated.

**G-101 · Shipments · tab strip is clipped at 1280 px** · D · P2
Status: open. OTO fits eight tabs in one row at its desktop width; in QBox the last tab shows as "All Ord…" and has no scroll cue.
QBox must: tighter tab padding, a horizontal scroll with edge fade, or an overflow menu; the active tab always scrolled into view.

**G-102 · Shipments · header filter row is too tall** · D · P2
Status: open. The Status cell stacks two selects (status and carrier sub-status) so the filter row is ~85 px; OTO's is one 32 px control. The date filter is a native `mm/dd/yyyy` input with browser chrome.
QBox must: one status control with a grouped list (status, then its carrier sub-statuses); a compact date-range popover; filter row ≤ 36 px.

**G-103 · Shipments · actions column is off screen** · D · P1
Status: open. At 1280 px the nine default Pending columns push **Ship now** and the ⋯ menu out of view (`shots2/shipments/list`), so the core action is hidden until the merchant scrolls inside the card.
QBox must: a sticky last column for Ship now and ⋯ (and a sticky first column for the checkbox and order id), or fewer default columns; same for Returns (G-106).

**G-104 · Dashboard · closed and processing are plain bars** · D (+ B for the breakdown) · P2
Status: open. OTO shows donuts with the total in the centre, and the processing section as three half-donuts (pending preparation, pending pickup, pending delivery) each with a sub-status legend. QBox shows one stacked bar with three counts.
QBox must: donut for closed orders; three half-donuts for processing with sub-status lists; B returns `processing.<group>.sub_statuses [{status, n}]`.

**G-105 · Dashboard · compare range and per-section controls** · D · P3
Status: open. Compare is a "previous period" checkbox; OTO takes a free compare range. Filters and presets are page-wide, not per section.
QBox must: optional custom compare range; per-section preset for the lower distribution widgets.

**G-106 · Returns · wrapping and clipped columns** · D · P2
Status: open. Order ids wrap ("ORD-7001" over two lines), customer names wrap, rows are ~52 px, and the reason and approval columns are off screen at 1280 px (`shots2/shipments/returns`).
QBox must: no-wrap with ellipsis, row ≤ 48 px, sticky actions / checkbox, the same bulk Orders / Notify / Print / Tools toolbar as Shipments.

**G-107 · Shipments · page header and banner push the table down** · D · P2
Status: open. Map view, Upload and Add order sit on a second row under the title and the "need a fix" banner sits above the tabs, so the first data row starts ~460 px down against ~320 px on OTO.
QBox must: put the three buttons on the title row, right aligned; fold the banner into the Needs action tab (badge plus a one-line hint) or make it dismissible.

**G-108 · Reports · catalog is 4 against OTO's 17** · B · P2
Status: open. `merchant_data_transfers.CATALOG` lists shipments, performance, COD, wallet; modes are export only.
QBox must: add shipment status log, daily stats, time stats, SLA breaches, failed delivery, carrier by city, returns, COD paid, orders by SKU, and a `view` mode (paged rows) beside export; D renders a report page for view mode (with G-066).

**G-109 · Top bar · language pill shows a blank colour block instead of a flag** · D · P3
Status: open. Every `shots2` screenshot shows a pink square next to "Eng" / "العربية".
QBox must: a real flag or a neutral globe icon.

**G-110 · Devices · screenshots predate the merged shell; list has no pager or export** · E · P3
Status: open. `shots/devices` still show the old sidebar ("Soon" badges, no bell, no Devices group); re-shoot on the merged shell. The list shows two rows with no pager, export or sort.
QBox must: re-shoot; add sort, pager and export when a merchant has many devices.

**G-111 · Shipping pages · in-page chip nav duplicates the sidebar** · D · P3
Status: open. Detail, New shipment, Calculator and COD wallet show a row of seven chips (Shipments, Labels, Pickups, …) that costs ~50 px and repeats the sidebar; OTO has none.
QBox must: remove `ShippingNav` chips from pages the sidebar already reaches; keep a "Back to shipments" link.

**G-112 · Shipment detail · six large action buttons wrap over two rows** · D · P3
Status: open. Open label, Copy tracking link, Label A4, Label thermal, Notify, Return to sender and Claim fill two rows (`shots2/shipments/detail`).
QBox must: one primary action plus the same grouped Print / Notify / Orders menus as the list row.

**G-113 · Communication center · cannot add an order comment** · D · P3
Status: open. OTO has a "New order comment" button; QBox's Order comments tab is read-only.
QBox must: compose a comment on a chosen shipment from the center (uses `shipments/{id}/comments/`).
