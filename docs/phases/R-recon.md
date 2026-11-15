# Phase R — Reconnaissance report

Date: 2026-11-15. Read-only: no code changed, nothing written to the VPS. VPS checks were `SELECT`-only (a read-only transaction) plus `ls`/`df`/`docker ps`.

**What this report does not cover yet.** I have no test merchant or staff login, so there was **no browser walkthrough**: no screenshots, no console/network error list, no page-speed, no RTL/mobile check. The page inventory below comes from the route tables in code. Section 10 lists what I need from you.

---

## 0. Read this first: five findings that change the plan

1. **The "dev" VPS is production.** `merchant.qbox.sa`, `super-admin.qbox.sa`, `factory.qbox.sa`, `backend.qbox.sa` and `dev.qbox.sa` all run on `69.62.125.223` against one database (`qbox_development`), with real merchants' data. `docs/DEPLOY-DEV.md` says the same. Moyasar is on `sk_test_`/`pk_test_` keys, so no real card is charged, but real merchants log in. The plan's "no staging, deploy straight to the VPS" therefore means deploying to production every time. I'll follow your instruction (deploy by hand after a backup) but every phase will be tagged "production deploy", and I recommend building staging before Phase 0 ships (see section 9).
2. **Much of Phases 0 and 5 already exists under other names.** There is a double-entry ledger (`financial_ledgeraccount/transaction/entry`: 79 transactions, 234 entries), per-order `Payment` rows (Moyasar), `Refund`, `CreditAccount` (the "wallet"), carrier settlement, `MerchantPayable`, `Payout`, `Settlement`, reconciliation runs, a ZATCA pipeline, usage billing (tiered fee, trial, dunning; flags OFF), and `platform_core.AuditEvent`. Phase 0 as written ("create `ledger_entries`") would build a second ledger next to this one. I propose **extending `financial_*`**, not creating new tables. Needs your OK (decision D1).
3. **There is no wallet to remove, but there is a credit balance.** "Wallet" is `financial.CreditAccount` + `CreditTransaction` (GRANT = top-up, USAGE, REFUND). Production has one account with credit rows, and its net balance is **0 SAR** (+327.75 grant, +43.70 refund, −371.45 usage). Removal is mostly UI + endpoints + settings; see section 6. Prepaid **shipment packs** (`shipping_shipmentpack`) are a third mechanism the plan doesn't mention: merchants buy N shipments in advance. That conflicts with "pay per shipment at checkout" and needs a decision (D2).
4. **The 5 SAR fee is not a separate fee in the data.** It lives as `markup_fixed_halalas = 500` on one pricing rule ("QBox platform fee (Aramex)"). `platform_fee_halalas` is **0 on all 47 quotes**. An owner decision on 2026-11-02 put the fee *inside* the single shipping line; the plan wants it as a separate line. See section 5.
5. **Tests have been run on the VPS** (`/root/qbox-ops/test-*.log`, `vps_test.sh`, about 70 logs on 13–15 Nov), against the rule in the plan and in my memory notes (a test run triggered the Hostinger CPU cap on 2026-10-05). I'm not touching it; flagging it so the rule is enforced from now on.

---

## 1. Architecture

```mermaid
flowchart LR
  subgraph Browser
    M[merchant.qbox.sa<br/>Next.js static export]
    S[super-admin.qbox.sa<br/>Next.js static export]
    F[factory.qbox.sa]
  end
  subgraph VPS[VPS 69.62.125.223 - 2 vCPU, 8 GB, nginx]
    N[nginx]
    subgraph Docker[docker compose project qbox-development]
      W[web: Django + DRF]
      WS[websocket / Channels]
      WK[celery worker + worker-sync + beat]
      MC[mqtt-consumer] --- MP[mqtt-publisher]
      PG[(Postgres 16<br/>qbox_development)]
      RD[(Redis)] --- RQ[RabbitMQ]
      EM[EMQX MQTT broker]
      MN[(MinIO)]
      MM[MediaMTX]
    end
  end
  M --> N
  S --> N
  F --> N
  N -->|static /var/www/qbox-panels/*/current| M
  N -->|backend.qbox.sa /api| W
  W --> PG
  W --> RD
  WK --> RQ
  WK --> PG
  EM <--> MC
  MP --> EM
  EM <-->|MQTT TLS 8883| L[QBox lockers]
  W -->|HTTPS| MOY[Moyasar gateway - test keys]
  W -->|SOAP/HTTPS| ARX[Aramex - UAT]
  W -->|HTTPS| SAL[Salla / Zid / Shopify / Woo / others]
  W -->|HTTPS| ZAT[ZATCA]
```

| Layer | Fact |
|---|---|
| Backend | Django / DRF (Python 3.12 in CI), repo `Qbox-Backend` (about 80 apps; `shipping`, `shipments`, `commerce`, `financial`, `subscription`, `superadmins`, `platform_core`, `merchants`, `sales_channels`, `warehouses`, `hardware_devices`, `mqtt*`, `zatca`-related, `packing`, …) |
| Panels | `Qbox-Frontend-Panels`: pnpm/turbo monorepo; apps `merchant-panel`, `superadmin-panel`, `factory-panel` (Next.js static export with a react-router SPA inside, built to `out/`); shared `packages/{api-client,design-system,ui,auth,permissions,…}`. The api-client is generated from the backend OpenAPI snapshot. |
| DB | Postgres 16 in Docker (`qbox-development-db`, DB `qbox_development`, about 270 MB), port 15432 on localhost |
| Queue / workers | Celery (worker, worker-sync, beat) on RabbitMQ + Redis |
| MQTT | EMQX (8883 public, 1884 local) + `mqtt-consumer`/`mqtt-publisher` containers |
| Payment gateway | **Moyasar**, test keys (`sk_test_`, `pk_test_`); hosted page + SDK + saved cards; webhook secret configured |
| Carriers | Aramex (`aramex*.py`, contract constants in `aramex_contract.py`), SMSA adapter, manual adapter; Aramex UAT only (the VPS IP times out to `ws.uat.aramex.net` as of 28 Oct, allow-list requested) |
| Sales channels | Salla, Zid, Shopify, WooCommerce, PrestaShop, OpenCart, Adobe Commerce, StoreHippo |
| ZATCA | In the backend (`ZATCA` setting block, superadmin `/zatca/*` pages: EGS units, seller profile, submissions, chain verify) |
| Feature flags / settings | `platform_core.settings_registry` (typed specs) + `platform_core_systemsetting` rows; not per-plan or per-merchant targeting, except `shipping.pilot_accounts` (email list) and `billing.pilot_merchants`. **Not** the plan's flag console. |
| Auth / RBAC | OTP + password login; `rbac/`, `roles_permissions/`, `accounts/permission_catalog.py`, staff roles such as OPS_AGENT, FINANCE, FINANCE_APPROVER. Not yet checked against the plan's seven roles, or for 2FA. |
| Audit | `platform_core.AuditEvent` (object, action, actor, reason) + older `ActivityLog`/`StaffActivityLog`. Before/after JSON not confirmed. |

---

## 2. VPS map (read-only)

| Item | Finding |
|---|---|
| OS / resources | Up 28 days, load 0.34, RAM 7.9 GB (3.7 GB available), disk 96 GB at **79 % used** (21 GB free; the plan aborts a deploy above 85 %, so there is little headroom) |
| Process manager | **Docker Compose** (project `qbox-development`, 15 containers incl. a `qbox-woo-test` WordPress stack running for 2 days) for the backend. Panels are static files served by nginx. `pm2-root` exists on the host but is not the app manager. |
| nginx sites | `backend.qbox.sa` (also answers `dev.qbox.sa`), `merchant.qbox.sa`, `super-admin.qbox.sa`, `factory.qbox.sa`, `test.qbox.sa` |
| TLS | Let's Encrypt, renews by cron. Expiry: backend 8 Feb 2027, merchant 7 Feb, super-admin 5 Feb, factory 10 Jan, test 14 Jan 2027. All OK (more than 55 days). |
| Backend code | `/var/www/Qbox-Back-End`, branch `main`, HEAD `8067e422` (same as local main; local is 88 commits ahead of `origin/main`, which means origin is **behind** what is deployed, so the deployed commit exists only on the VPS and this laptop) |
| Panels | `/var/www/qbox-panels/<panel>/releases/<sha>` with a `current` symlink and `activate-release.sh` (health check, rollback); `deploy.log` per panel |
| Backups | `/root/qbox-ops/backup-daily.sh` runs by cron at 23:30 daily; dumps in `/root/backups/daily`, `/root/backups/manual` (last: `pre-homeowner-removal-20261115-0945.dump`). **Off-server copy: none found.** Restore rehearsal script exists (`/root/qbox-ops/rehearse.sh`). |
| Other cron | certbot, docker prune (weekly/daily), `archive-app-logs.sh` |
| Existing deploy method | **Two coexisting methods.** (a) GitHub Actions `deploy.yml` on push to `main`: backend standards checks (ruff, sizes, complexity, import contracts, endpoint snapshot) then `deploy.sh` on the VPS (pull, build, backup only if migrations pending, migrate, collectstatic, restart, health gate, rollback); panels: lint/typecheck/build on the runner, upload to `releases/<sha>`, symlink switch. (b) By-hand deploys from the laptop (about 90 `deploy-*.log` files), used for branches and anything not yet pushed. |
| Staging | **None.** Owner to-do since 28 Oct (`DEPLOY-DEV.md` §3 has the design). |

Plan vs reality on deploys: the plan says "manual SSH deploy"; `main` pushes already auto-deploy through Actions. My memory notes say you push `main` yourself. I'll **deploy by hand over SSH** as instructed and will **not** push `main` (a push would trigger the pipeline on its own). Decision D5.

---

## 3. Page inventory

Built from the route tables (`superadmin-panel` has 55 route strings, `merchant-panel` 107). Browser status is *not yet visited* for every row.

### Super admin (`super-admin.qbox.sa`)

| Group | Routes |
|---|---|
| Dashboard | `/dashboard/super-admin` |
| Merchants | `/merchants`, `/merchants/:id`, `/stores`, `/merchant-applications` (+`/:id`, `/:id/:tab`), `/site-requests` (+`/:id`) |
| Shipping | `/shipping/shipments`, `/shipping/queues`, `/shipping/carriers`, `/shipping/pricing-rules`, `/shipping/packs`, `/shipping/cod`, `/shipping/controls`, `/allshipments` |
| Billing and finance | `/revenue`, `/subscriptionmanagement`, `/pricing-tiers`, `/promotions`, `/finance/prices`, `/finance/reconciliation`, `/finance/moyasar-settlements`, `/finance/refund-requests` |
| ZATCA | `/zatca/submissions` (+`/:publicId`), `/zatca/egs-units` (+new, `/:id`), `/zatca/seller-profile`, `/zatca/verify-chain` |
| QBoxes | `/allqboxes` |
| System / admin | `/email-log` (+`/:id`), `/activitylogs`, `/staffs`, `/settingpage`, account page; login, OTP, password reset |

Not present in the super admin at all (vs the plan): money flags page, revenue **reconciliation** across dashboard/ledger/invoice (a `/finance/reconciliation` page exists; I haven't read what it reconciles), RBAC matrix editor, approval inbox, 2FA, merchant 360 (a merchant detail exists), claims, carrier contracts/rate-card upload, settlements to merchants, fleet console beyond `/allqboxes`, feature-flag console, notification templates, integration monitor, support tickets.

### Merchant (`merchant.qbox.sa`)

| Group | Routes |
|---|---|
| Home / setup | `/store-home`, `/get-started`, `/setup/*` (account, address, booking, choose, installation, live, pay, quality, review, scheduled, sign-off, site), `/onboarding/*`, `/application` |
| Shipping | `/shipments` (list, `/new`, `/:id`, `/labels`, `/pickups`, `/returns`, `/cod`, `/plan`, `/settings`), `/orders` (+`/:publicId`), `/store-orders`, `/price-calculator`, `/shipping-partners`, `/shipping-routes`, `/packaging`, `/warehouses` |
| Stores / catalog | `/stores` (+new/claim/setup/importing), `/store-settings`, `/store-sync-health`, `/products`, `/coupons`, `/customers` (+import, duplicates, add) |
| Money | `/billing` (+documents, statements), `/settings/wallet` ("Payments and invoices"), `/shipments/plan` ("Shipping payments"), `/shipments/cod` ("COD wallet"), `/payout`, `/payouts`, `/subscription`, `/settings/subscription`, `/checkout/:sessionId` (+`/result`) |
| Lockers | `/lockers`, `/qbox`, `/qbox/request`, `/devices/*`, `/installations`, `/installation/*`, `/account-settings/qbox`, `/account-settings/installation` |
| Insights | `/performance/dashboard`, `/performance/analysis`, `/performance/reports`, `/activity`, `/notifications` |
| Settings | `/settings` (+boxes, communication, customer-rates, notifications, security, shipping-rules, users, wallet, subscription), `/business-settings`, `/account-settings`, `/return-portal`, `/support`, `/customer-service` |

Not present vs plan: plans/entitlement compare page with usage vs limits, 2FA for merchant users, bulk CSV shipment upload with preview (an import exists for orders/customers), claims, announcements banner. I haven't verified COD settlement history/statements.

---

## 4. The revenue bug: "20 paid shipments" vs "Nothing charged"

**Status: root cause located in code and confirmed against production data. Not yet reproduced in a browser (no login).**

### Data (read-only SQL)

| Fact | Value |
|---|---|
| PAID orders linked to a shipment | **20**, and **all 20 are UAT (carrier test) shipments** |
| of those, paid by credit balance with a pack use | 13 (total 284.05 SAR) |
| of those, paid by card (Moyasar test payment) | 7 (total 193.20 SAR) |
| Live (non-UAT) outbound shipments | **21**: 15 CANCELLED, 3 DRAFT, 3 DELIVERED. **None has an order, payment or booking.** |
| UAT outbound shipments | 25 |
| `ShipmentQuote.platform_fee_halalas > 0` | 0 of 47 quotes |

### Cause

1. **The dashboards count UAT shipments; the shipment list hides them.**
   - Merchant dashboard `dashboard/services/merchant.py:76-87` sums `Order.total_minor` for `PAID/COMPLETED/PARTIALLY_REFUNDED` orders of every shipment of the account, with **no `live_only` filter**, so test shipments count as revenue (and count as "paid").
   - Super admin dashboard revenue `superadmins/services/dashboard/finance.py:33` counts `ShipmentQuote(status=ORDERED, order__status=PAID)` with no UAT filter either.
   - The super admin shipments list `shipping/api/ops_admin_views.py:77-79` defaults to `uat.live_only(qs)`. Every row it shows is one of the 21 live shipments, none of which has an order or payment. So `pack_reports.paid_with()` (`shipping/services/pack_reports.py:33-43`) correctly returns `NONE` and the UI prints "Nothing charged" (`ShipmentsOpsPage.tsx:13,106`).
   - Switching the list to environment = UAT should show PREPAID/CARD for those 20 (my reading of the code; to confirm in the browser).
2. **`paid_with()` is the wrong source of truth.** It guesses from `ShipmentPackUse` and `Payment`, never from the order or the ledger. It has no case for "paid with credit balance" (a credit-paid order whose pack use was refunded falls to NONE: the 3 REFUNDED/cancelled UAT rows), and it can't tell "free test", "no order" and "refunded" apart. That's exactly what Phase 0 should replace.
3. **Three LIVE shipments are DELIVERED with no order, booking or payment** (created 30 Oct). Either they came in through a path that bypasses checkout or they're imported/test rows. Need an explanation before any backfill. (Question Q1.)

### Proposed fix (Phase 0, not applied)

- One definition of "charged": read from the ledger/orders for the shipment, show `sell + fee + VAT` and the payment method (card / saved card / pack / credit / none, with a reason).
- Every dashboard figure and the list go through one selector that applies an explicit environment filter (LIVE by default, UAT shown separately).
- Reconciliation page: dashboard vs ledger vs invoices, per month, with UAT excluded and shown as its own row.
- A dry-run backfill is **not** needed for the 20 UAT orders (nothing to restate; they stay test data). The 3 live delivered shipments need your decision first.

---

## 5. Where the 5 SAR fee, carrier cost and sell price are calculated

| Place | What it does |
|---|---|
| `shipping/services/aramex_contract.py` | Contract constants as data: 14.00 SAR to 10 kg, +1.00 per extra kg, COD charge 5.00, `PLATFORM_FEE_HALALAS = 500`; installs the carrier, rate card and the pricing rule "QBox platform fee (Aramex)" with **`markup_fixed_halalas = 500`, `platform_fee_halalas = 0`** |
| `shipping/services/pricing.py` (about 195-235) | The quote: chargeable weight, zone, `carrier_cost` / `rate_card_cost`, `contract_adjustments`, `pricing_rule_for(...)`, then `flat_platform_fee(...)`, then `rating.build(...)`. Raises `QUOTE_BELOW_COST` (the below-cost guard). |
| `shipping/services/rating.py` | `build()`: `taxable = carrier_cost + markup + platform_fee + cod_fee − discount`; VAT; total; below-cost enforcement |
| `subscription/services/usage.py:94` `flat_platform_fee()` | Returns the rule's `platform_fee_halalas`, **or 0 for merchants once `billing.usage_billing_enabled`** (the tiered usage fee replaces the flat fee). Flags are OFF today. |
| `subscription/services/usage*.py`, `usage_invoicing.py`, `tiers` | Tiered per-shipment fee, trial waivers, invoicing to `PLATFORM_FEES` ledger account, `UNPAID_PLATFORM_FEES` restriction |
| `shipping/models.py` (`ShipmentPricingRule` ~138, `ShipmentQuote` ~168-192) | Rule fields (`markup_bps`, `markup_fixed_halalas`, `platform_fee_halalas`); quote snapshot columns (carrier cost, markup, fee, discount, COD fee, VAT, total) |
| `shipping/services/calculator.py:21` | `fee = markup + platform_fee` shown to merchants as one number (cost is hidden) |
| `shipping/services/orders.py:90,112` | Order `fee_minor = quote.platform_fee_halalas`, pricing snapshot copied onto the order item |
| `shipping/services/ledger.py:78-133` | Journal on payment: card clearing, credit, shipping revenue, `PLATFORM_FEES` (line 111), VAT output |
| `shipping/services/merchant_wallet.py:24`, `merchant_analysis_tabs.py:132`, `merchant_reports.py:129`, `merchant_shipment_list.py:102` | Merchant-side breakdowns and reports (fee folded into the "shipping" line; `platform_fee_line_halalas` hard-wired to 0) |
| `superadmins/services/dashboard/finance.py:30`, `superadmins/services/merchant_workspace.py:155,240` | Back-office "margin" = markup + fee + COD fee − discount, computed from quotes (not the ledger) |
| `shipping/api/ops_admin_views.py:161`, `shipping/api/serializers.py:83,108`, `merchant_ship_views.py:53`, `views.py:324` | API fields exposing the numbers |
| `shipping/testing.py:142-143` | Test fixtures (homeowner/merchant rules, platform fee 50/300) |
| Panels (to verify in Phase 0) | `PriceCalculatorPage.tsx`, `ShipDialog.tsx`, `CheckoutPage.tsx`, `ShipmentsTable.tsx` (display only; I haven't confirmed any client-side math) |

Gaps vs the plan: no `fee_rules` table (the fee is a field on a pricing rule); no separate fee line; margin is derived from quotes, not stored as a ledger row; the fee is 5 SAR only for Aramex (the `aramex_contract` installer), nothing sets it for other carriers; no `carrier_contracts`/`rate_cards` versioning with a contract-version snapshot on the quote (rate cards exist as `rate_card_entry_id`).

---

## 6. Wallet and top-up code to remove or hide

**Backend**

| Item | Path |
|---|---|
| Top-up purpose and payment | `shipping/services/wallet_topup.py`; `financial/checkout/registry.py` (purpose registration) |
| Wallet endpoints | `shipping/api/merchant_wallet_views.py` (`/wallet/transactions/`), `merchant_views.WalletView` (`/shipping/wallet/`), routes in `shipping/api/merchant_urls.py:72-73` |
| Wallet read model | `shipping/services/merchant_wallet.py` (movements + breakdown). This is also the panel's "Payments and invoices" data, so it needs replacing, not just deleting. |
| Credit use at checkout | `shipping/services/orders.py` (`use_credit`, `_apply_credit`, `credit_balance`, release on card failure); `financial/models/credit.py`, `financial/services.py`, `financial/views.py` |
| Refund to credit | `shipping/services/refunds.py` (credit lines at 105, 130), setting `QBOX_REFUND_TO_WALLET`, `QBOX_REFUND_SPLIT` |
| Claims paid to wallet | setting `shipping.claims_payouts_enabled` |
| Settings | `shipping.wallet_topup_enabled` (OFF), `shipping.topup_min_halalas`, `shipping.topup_max_halalas`, `shipping.merchant_wallet_charges_enabled` (**misnamed: it is the card-payment switch**, OFF; `shipping.pilot_accounts` currently has one merchant) |
| Pack purchase using credit | `shipping/services/shipment_packs.py`, `adjustments.py` (credit-paid adjustments) |
| Other | `shipping/management/commands/wallet_retirement_report.py` (someone already planned retirement), `merchant_data_transfers.py`, `merchant_report_exports.py`, `superadmins/services/merchant_workspace.py`, `accounts/permission_catalog.py` |
| Data | `financial_creditaccount` / `financial_credittransaction`: keep (history, audit). Net balance today 0. |

**Panels**

- Merchant: `features/shipping/WalletPage.tsx` (route `/settings/wallet`, menu label "Payments and invoices", icon `WalletIcon`, `views/Sidebar/index.tsx:46,317`); nav entries in `features/shell/navigation.tsx:103-141` and `sidebarSections.tsx:28,71`; "COD wallet" (`/shipments/cod`) is COD, **not** the wallet, but the name must change to "COD balance"; `features/billing/SummaryCards.tsx`, `ShipDialog.tsx`, `PriceCalculatorPage.tsx`, `shipping.service.ts` (`wallet()` call; `ShippingNav.tsx:23` reads `wallet.uat` just to show the UAT banner, so that needs a new source before the endpoint goes), `features/setup/steps/LiveStep.tsx`, `StoreFigures.tsx`, `SectionsTop.tsx`, `NotificationSettingsPage.tsx`, `ImportModal.tsx`, `returns.service.ts`.
- Super admin: `ShippingControlsPage.tsx` (wallet/top-up switches), `types/qboxType.ts`.
- API client: `packages/api-client/src/generated/qbox-v1.ts` regenerates from the backend snapshot.

Risk: wallet/credit is woven through checkout, refunds, adjustments and packs. Removal order: hide the UI, then stop new grants, then replace "credit applied" with card-only plus refund to original card, then drop dead endpoints. Also note `/payout` and `/payouts` merchant routes exist.

---

## 7. Money, COD and finance today (for Phases 0, 3, 5)

- Per-shipment checkout by Moyasar exists (`shipping.merchant_wallet_charges_enabled` gates it; `shipping.uat_card_checkout` is **ON** in production, so UAT shipments also go through the test-card checkout).
- Ledger: double-entry (`financial_ledger*`), chart in `financial/chart.py` (`MOYASAR_CLEARING`, `CUSTOMER_CREDITS`, `SHIPPING_REVENUE`, `PLATFORM_FEES`, `VAT_OUTPUT`, …). Not append-only enforced at DB level that I could see (not checked).
- COD: `shipping/services/cod.py` (330 lines) and superadmin `/shipping/cod` ("COD reconciliation": stages, ageing with carrier). `financial_merchantpayable`, `payout`, `settlement` tables exist but have **0 rows**; a merchant-facing COD balance and a staff settlement flow to the merchant IBAN are not evidenced. Needs a deeper read in Phase 5.
- Carrier settlement: `shipping/services/settlement.py` (carrier invoice CSV, reconcile against bookings, MATCHED / AMOUNT_DIFF / UNKNOWN_AWB / DUPLICATE). A partial start on the plan's Phase 3 invoice import.
- Moyasar settlement import + reconciliation pages exist in the super admin.
- Subscriptions: usage billing (trial, tiers, dunning, restrict-on-unpaid) built, **all `billing.*` flags OFF** per my notes.
- Maker-checker: not found in the superadmin (refund requests page exists; I haven't verified two-person approval).

---

## 8. Bug and risk list (ranked)

| # | Sev | Finding |
|---|---|---|
| 1 | **High** | Dashboards count UAT test orders as revenue/paid; the list hides them, so numbers can never match (section 4) |
| 2 | **High** | The dev VPS is production; every "deploy" touches real merchants; no staging; backups are not off-server |
| 3 | **High** | 5 SAR fee is stored as a markup on one carrier's rule; `platform_fee_halalas` is 0 everywhere; any carrier other than Aramex has no fee rule |
| 4 | **High** | Local `main` is 88 commits ahead of `origin/main` (backend) and 51 (panels): the deployed code is not on GitHub. One disk loss would lose work. |
| 5 | Med | 3 live DELIVERED shipments with no order/booking/payment (data integrity question) |
| 6 | Med | `paid_with()` can't express credit/refund/free cases ("Nothing charged" is the fallback for all of them) |
| 7 | Med | Disk at 79 %; a Woo test stack is running on the production VPS |
| 8 | Med | Setting named `merchant_wallet_charges_enabled` actually enables card payment; it will confuse once wallets are gone |
| 9 | Med | Tests have been run on the VPS despite the rule (section 0, point 5) |
| 10 | Low | Merchant nav labels: "COD wallet", "Payments and invoices" under a wallet icon |
| 11 | Low | `docs/PLAN.md` says copy section 1 into `CLAUDE.md`: **no root or backend `CLAUDE.md` exists**. Panels' `CLAUDE.md` only says `@AGENTS.md`. |

Not yet assessed (needs the browser and credentials): console errors, failed network calls, slow pages, RTL/translation gaps, broken links.

---

## 9. Gap list against the plan

| Phase | Already there | Missing |
|---|---|---|
| 0 Ledger/revenue | double-entry ledger, order and payment records, fee inside price, superadmin reconciliation page, Moyasar settlement import | single revenue source with UAT split, separate fee line, `fee_rules`, backfill for the 3 live rows, "money flags" page with history, fixed list column |
| 1 Access/audit | staff roles, `AuditEvent`, activity logs | role matrix editor, TOTP 2FA, session revoke, maker-checker inbox, impersonation controls (all unverified, I need to read the code) |
| 3 Contracts/margin | Aramex contract as data, rate card, pricing rules, below-cost guard, carrier invoice reconcile | versioned contracts and diff, upload with preview, simulator, scorecards, snapshot of contract version on the quote |
| 5 Finance/COD | payments, refunds, ZATCA, COD reconciliation page, payable/payout/settlement tables (empty) | COD balance for merchants, maker-checker settlements to IBAN, bank file, statements, dunning is built but OFF |
| 2 Merchant 360/plans | merchant detail page, KYB review, subscription tiers | plan/module/entitlement engine, lifecycle state machine, overrides |
| 4 Ops desk | queues page, shipments page, packs | global search, claims, bulk actions, rebook |
| 6 Fleet | `/allqboxes`, devices, MQTT stack, factory panel | fleet console, remote commands with ack, firmware rollout, alerts |
| 7 Command center | dashboard | ledger-based KPIs, risk, analytics |
| 8 Platform ops | settings registry, email log | flag console, templates, integration monitor, tickets, PDPL workflow, Sentry/uptime alerts |

**Staging proposal (cheapest safe):** use the existing design in `docs/DEPLOY-DEV.md` §3(a): a second compose project `qbox-staging` on the same VPS (own DB, ports 28080 and up, memory limits totalling 1.5 GB, worker concurrency 1), nginx hosts `staging-merchant.qbox.sa`, `staging-admin.qbox.sa`, `staging.qbox.sa`, Moyasar test keys, Aramex UAT, all money flags OFF. Needs 3 DNS records and about 1.5 GB RAM (3.7 GB available now; disk is the tighter limit at 79 %). A separate small VPS is cleaner but costs money. This is a server change, so I'll wait for your go.

---

## 10. What I need from you (blocking Phase 0)

**Credentials (I found none in `.env*`; I only looked at variable names, not values):**
- Test **merchant** login for `merchant.qbox.sa` (email + how OTP is delivered, or a password), preferably one that is not a real merchant.
- Test **staff** logins for `super-admin.qbox.sa`: at least a super admin, a finance role and a read-only role.
- Confirm the gateway: the code uses **Moyasar** in test mode (`sk_test_`). Is that the one?

**Decisions**
- **D1.** Extend the existing `financial_*` ledger and `ShipmentPricingRule` (recommended), or build the plan's new `ledger_entries` / `fee_rules` tables beside them?
- **D2.** Prepaid shipment packs: remove them (pure pay-at-checkout), or keep them as a prepay option? They conflict with "no free shipments / pay at checkout".
- **D3.** The 5 SAR fee: keep it inside the single shipping line (your 2 Nov decision) or show it as a separate line to the merchant (plan)? And should it apply to every carrier?
- **D4.** Staging: approve the same-VPS staging stack (section 9) before Phase 0 ships, or accept production deploys with backups for now?
- **D5.** Deploy path: I'll deploy by hand over SSH and not push `main` (pushing triggers the Actions auto-deploy). Please push or authorise the push of the 88 + 51 unpushed commits when you want GitHub to be current.

**Questions**
- Q1. Who created the 3 live DELIVERED shipments from 30 Oct with no order, and can they be treated as test data?
- Q2. May I add the root `CLAUDE.md` (rules from PLAN.md §1, kept short) in the repo?
- Q3. May I read-only `SELECT` against production data in later phases for reconciliation (as I did here)?
- Q4. `qbox-woo-test` containers on the VPS (2 days up): leave or stop? (Q4)
