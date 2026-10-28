# OTO-parity streams: frozen contracts between agents

Frozen 2026-10-28 by the lead. Agents build against this file. A change goes through the lead (report it as an open issue; do not change another stream's side).
Device ↔ backend contract: `contracts/mqtt/device-control-plane-v2.md` (frozen) + `contracts/api/locker-device-v2-addendum-merchant-lockers.md` (built).

## 1. Branches and worktrees

All off `feature/oto-parity`. Only the lead merges into `feature/oto-parity` and pushes. Agents commit on their own branch and never push.

| Agent | Repo | Worktree (`/home/hassaanqazi/Documents/Qbox-WorkSpace/.worktrees/…`) | Branch |
|---|---|---|---|
| A research / parity | workspace (`docs/oto-reference/`) | the workspace root (docs only) | none (lead commits) |
| B shipping backend | Qbox-Backend | `oto-b-shipping-be` | `oto/b-shipping` |
| C channels + developer APIs | Qbox-Backend | `oto-c-channels-be` | `oto/c-channels` |
| D merchant panel | Qbox-Frontend-Panels | `oto-d-panel-fe` | `oto/d-panel` |
| E1 devices backend | Qbox-Backend | `oto-e-devices-be` | `oto/e-devices` |
| E2 devices panel | Qbox-Frontend-Panels | `oto-e-devices-fe` | `oto/e-devices` |
| F QA | both | later, off the merged branch | `oto/f-qa` |

## 2. File ownership (no two agents edit the same file)

**Backend**
- B: `shipping/**` except the locker files below; `shipments/**` except `shipments/services/device_simulator.py` and the device portal views; `notifications/**`; `financial/**` only where wallet/pricing needs it.
- C: `sales_channels/**`, `channel_orders/**`, `merchant_customers/**`, new app `merchant_api/` (API keys, outbound webhooks).
- E: `hardware_devices/**`, `cameras/**`, `devices_telemetry/**`, `mqtt_consumer/**`, `mqtt_publisher/**`, `mediamtx/**`, `shipments/services/device_simulator.py` and its management command, `shipping/services/locker_codes.py`, `locker_scans.py`, `merchant_lockers.py` and their tests, new module `hardware_devices/merchant/` (merchant Devices API).
- **Shared hotspots, append-only** (add your lines, never reorder or reformat others'): `config/settings/*.py` (INSTALLED_APPS, settings), `core/api_v1_urls.py`, `merchants/access_scope.py`, `accounts/membership.py` (capabilities), the endpoint snapshot under `scripts/standards/`, `.env.example`. The lead resolves conflicts at merge and regenerates the snapshot.
- Migrations: only in your own apps. Additive only (no drops, no renames, no data deletes). Name them descriptively.

**Panel (`apps/merchant-panel/`)**
- D: everything except E's paths. D alone edits `views/Sidebar/index.tsx` (routes), `features/shell/navigation.tsx` (menu), `locales/en.json`, `locales/ar.json`.
- E: `src/features/devices/**`, `src/features/shipping/LockersPage.tsx`, `src/features/shipping/LockerCard.tsx`, `src/services/devices.service.ts`, `src/locales/devices.en.json`, `src/locales/devices.ar.json`, the merge of those two files in `src/sources/i18n.ts`, `src/test/devices*.test.tsx`, `e2e/devices*.spec.ts`. E exports `DevicesRoutes` from `src/features/devices/routes.tsx`; D adds the menu entries `Devices` (`/devices`) and keeps `My lockers` (`/lockers`) in the QBox group and mounts `<Route path="/devices/*" element={<DevicesRoutes/>}/>` when E's branch lands (the lead does it if D is done first).

## 3. Frozen enums

Shipment status → merchant tab (`shipping/services/merchant_shipments.py::TABS`, unchanged):

| Tab key | Label | Statuses |
|---|---|---|
| `pending` | Pending orders | DRAFT, READY, PENDING_PAYMENT, PAID, BOOKING, BOOKING_FAILED, BOOKED |
| `awaiting_pickup` | Awaiting pickup | AWAITING_DROPOFF, READY_FOR_PICKUP |
| `in_transit` | Currently shipping | PICKED_UP, IN_TRANSIT, OUT_FOR_DELIVERY |
| `on_hold` | Shipment on hold | EXCEPTION, ATTEMPT_FAILED, AT_CARRIER_POINT |
| `delivered` | Delivered | DELIVERED, DELIVERED_TO_QBOX, COLLECTED |
| `returned` | Returned | RETURNED, RETURN_DELIVERED |
| `canceled` | Canceled orders | CANCELLED, EXPIRED |
| `all` | All orders | every status |

A shipment in a merchant locker waiting for the customer shows the badge "At locker" (sub-status `at_locker: true` on the row) in the Currently shipping tab.

Return tabs (new, B): `in_progress` (return requested/approved, reverse shipment not yet delivered), `returned` (reverse shipment delivered to the merchant), `completed` (refund or restock closed), `rejected` (rejected or cancelled). Return fields: `return_method` (`PICKUP` | `DROPOFF` | `LOCKER`), `return_type` (`RETURN` | `EXCHANGE`), `approval` (`PENDING` | `APPROVED` | `REJECTED`), `reason_code` + `reason_text`.

Payment method (row `payment_method`): `COD`, `PREPAID`, plus the store's label in `payment_label` (mada, credit card, tabby, tamara …).

Device capabilities (E, in `accounts/membership.py`): `devices_view`, `devices_manage`, `devices_stream`, `devices_remote_open` (owner only).

## 4. API shapes the panel builds against (all under `/api/v1/`, standard envelope `{success, data, meta}` / `{success: false, errors: {code, message, fields}}`)

Existing endpoints (`merchant-shipping/*`, `integrations/*`, `notifications/*`) keep their shapes. New or extended:

**B**
- `GET merchant-shipping/dashboard/?date_from&date_to&compare_from&compare_to&store&warehouse` → `{counts: {<tab>: n}, overview: {new_orders, new_cod_orders, deliveries, orders_amount_halalas, cod_amount_halalas, delivery_amount_halalas} each as {value, previous, change_pct}, closed: {delivered, returned, canceled}, processing: {pending_preparation, pending_pickup, pending_delivery}, distribution: {daily: [{date, n}], hourly: [{hour, n}]}, top_destinations: [{city, n}], carriers: [{carrier, n}], warehouses: [{warehouse, n}], channels: [{channel, n}], payment_methods: [{method, n}]}`
- `GET merchant-shipping/analysis/?tab=overview|sla|carrier|accounting|sales|receivers&date_from&date_to` (extends the existing `analysis/`) → overview: `{pending_pickup, pending_delivery, total_pending, pickup_aging: [{bucket, n}], delivery_aging: [{bucket, n}], pending_by_carrier: [{carrier, n}]}` with buckets `d1`…`d7`, `w1`…`w4`, `w4_plus`; other tabs: `{rows: [...], totals: {...}}` documented in OpenAPI.
- `GET merchant-shipping/returns/?tab=&date_from&date_to&q&page&page_size` → rows `{public_id, order_reference, customer_name, requested_at, status, return_to, shipment_number, carrier, return_method, return_type, reason_text, approval}` + `meta.counts` per return tab. `POST merchant-shipping/returns/` (create from a delivered shipment, `Idempotency-Key`), `POST merchant-shipping/returns/{id}/approve|reject/`.
- `GET merchant-shipping/failed-deliveries/` (exists as Customer service data; adds `meta.totals`).
- `GET notifications/?unread=true` + `meta.unread_count` (bell), `GET/PUT notifications/preferences/` → `[{event, group, in_app, email, sms, whatsapp}]`.
- `GET merchant-shipping/data-transfers/?kind=upload|download` → `{id, kind, name, status, rows, errors, created_at, file_url}` (uploads = existing `imports/`, downloads = generated report files).
- `GET merchant-shipping/reports/` → report catalog `[{kind, group: orders|shipments, title, description}]`; generating keeps `reports/<kind>/`.
- `POST merchant-shipping/shipments/{id}/ship/` keeps requiring `Idempotency-Key` and the chosen `service_id`.

**C**
- `GET integrations/channels/catalog/` → `[{key, name, description, status: AVAILABLE|COMING_SOON, connected: bool}]` (Salla, Zid available).
- `GET/POST/DELETE merchant-api/keys/` → `{id, name, prefix, scopes, created_at, last_used_at, revoked_at}`; the POST response alone includes `secret` once.
- `GET/POST/PATCH/DELETE merchant-api/webhooks/` → `{id, url, events, active, secret_hint, last_delivery: {at, status_code}}`; `POST merchant-api/webhooks/{id}/test/`; `GET merchant-api/webhooks/{id}/deliveries/`.

**E**
- `contracts/mqtt/device-control-plane-v2.md` §9. Device list rows: `{device_uid, name, model, online, last_seen_at, firmware_version, network: {ssid, signal_percent}, compartments: {total, occupied}, alerts_open, site_name}`; detail adds the latest telemetry report (§5.1 fields), cameras, open alerts, recent commands.

## 5. Shared engineering rules (every agent)

- Read the repo's `AGENTS.md` first. Respect the standards ratchets (`scripts/standards/run.sh`: 300-line files, C901 baseline, import-linter, endpoint snapshot) and the panel's `check-no-fixtures`. Never raise a limit or baseline.
- Money in halalas; DB transactions around money; `Idempotency-Key` on money and booking endpoints; external calls through the existing outbox/queue; retries only for safe calls; secrets never logged; audit log for sensitive actions; permission + merchant scope on every endpoint; throttles on public and device endpoints; OpenAPI (drf-spectacular) annotations on new views.
- Flags: every new money, auto-ship, store-write or device-command path ships behind a setting that defaults OFF. Never turn one on.
- **8 GB laptop: heavy commands run one at a time, machine-wide.** Backend tests only through `…/scratchpad/btest.sh <letter> <labels>` (own DB, `--keepdb`, `--parallel 1`, waits for the lock). Any vitest / tsc / eslint on the whole app / next build / Playwright / pnpm install only through `…/scratchpad/heavy.sh <cmd>`. Never run a full gate locally, never run two at once, never start a dev server on 3000–3003 (the owner's), never point anything at `backend.qbox.sa` or the VPS.
- Commit small, with explicit paths (`git add <paths>`; never `git add -A`, `commit -a`, or `ruff format .`). Format only your own files. Message style: `feat(scope): …` with the attribution line `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
- Never push, never merge, never touch `main`, the VPS, OTO data, real Salla stores, or Aramex production.
- Report back with: what changed (commits), tests run (exact commands + results), open issues and anything another stream must know.

## 6. Lead decisions after the OTO audit (2026-10-28, `docs/oto-reference/GAPS.md`)

- G-022: the return enums in §3 stay frozen; add `scope: FULL | PARTIAL` (and `return_method` may gain `IN_STORE`, additive). OTO's "waiting return shipment" maps to `in_progress`.
- G-016/G-017: carrier sub-statuses are an additive `sub_status` (code + label) on rows and a filter; the tab enum is unchanged.
- G-013: QBox does NOT save parcel data when the merchant only asks for prices; parcel edits are saved only by an explicit Save / ship.
- G-008: list rows carry `allowed_actions: [...]` computed by the backend (B); the panel (D) shows menus from it.
- Gap ownership: each agent takes its own GAPS.md tickets after its current scope, P1 first, then P2; P3 only if time remains.
