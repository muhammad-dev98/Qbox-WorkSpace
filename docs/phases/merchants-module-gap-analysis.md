# Merchants module: gap analysis and improvement plan (2026-11-17)

Audited: super admin panel `features/merchants/*` (about 2,500 lines), backend `superadmins/api/views/merchant_tabs.py`, `services/merchant_360.py`, `merchant_analytics.py`, `merchant_workspace.py`.
Benchmark: what Shopify Plus partner admin, Stripe Dashboard customers, OTO and Aramex account managers give an operations/finance team for one account.

## What is already good
Server-side list with filters, sort and CSV; 11 detail tabs; per-shipment revenue with live/test separation; audited exports; masked phone in the list.

## Gaps, by tab (priority: P1 do now, P2 next, P3 later)

| Area | Gap | Pri |
|---|---|---|
| Merchant list | No KPI strip (total, active, pending KYB, no QBox, revenue 30d); no revenue or last-activity column; no saved views; no column chooser; no bulk select/export of selected; no health badge | P1 |
| Merchant header | No account actions (suspend / reactivate with reason, audited, maker-checker where money is involved); no internal staff notes; no copy-ID; no health score; no "last active" | P1 |
| Orders tab | Search only: no status/store/date filters, no sort, no CSV, no totals, no link to the order | P1 |
| Customers tab | Search only: no source/status filter, no sort, no CSV, no lifetime value, no last order date | P1 |
| Shipments tab | Reuses the global shipments table: no status/carrier/date filter inside the tab, no per-shipment revenue column, no CSV | P1 |
| Stores tab | No sync health (last sync, failures), no order counts per store, no webhook status | P2 |
| QBoxes tab | No utilisation (parcels per box), no online/offline history, no link to the device page | P2 |
| Charges tab | Good; add refund state and payment-method filter | P2 |
| COD | No COD balance (pending / available), no settlement history for the merchant | P1 (money rule: read-only) |
| Subscription / plan | No tab: plan, modules, renewal date, usage vs limits | P2 |
| Documents / KYB | Profile shows data; no document list with expiry and review history in one place | P2 |
| Team | Read-only: no last login, no 2FA state, no role change | P3 |
| Activity | Audit only: no filter by actor/type/date, no export | P2 |
| Support | No tickets, calls or notes timeline | P3 |
| Quality | Arabic and 390 px layout unchecked; no Playwright spec for the new tabs; no loading skeleton parity | P1 |
| Performance | Orders/customers/list queries need index review at 10k+ merchants | P2 |

## Plan
Batch 1 (now): list KPI strip + revenue/last-activity columns; orders, customers, shipments tables get filters, sort, totals and CSV (one shared backend filter helper); COD tab; header actions (suspend/reactivate with reason, staff notes) all audited.
Batch 2: stores health, QBox utilisation, subscription tab, KYB documents, activity filters/export, Charges refinements.
Batch 3: team actions, support timeline, saved views, Arabic/mobile pass, Playwright specs, index review.

Rules kept: money integer halalas, no new ledger, audit event per staff action, feature flags default OFF for anything that changes data (suspend, notes), server-side pagination on every list, masked PII in lists.
