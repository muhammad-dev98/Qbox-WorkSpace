# QBox fulfilment platform: runbook (OTO-parity release)

Audience: whoever operates the platform (owner, on-call engineer). This describes the `feature/oto-parity` release as built on 2026-10-28.
Nothing in it is deployed yet (`docs/DEPLOY-DEV.md`). More detail per area lives in the repo docs linked in each section.

## 1. Map of the system

| Part | Repo | What it does |
|---|---|---|
| Backend | `Qbox-Backend` | Django/DRF, PostgreSQL, Redis, Celery (worker + beat), outbox for external calls, EMQX (MQTT), MediaMTX (live video) |
| Merchant panel | `Qbox-Frontend-Panels/apps/merchant-panel` | Static Next.js export + react-router; OTO-style pages, EN/AR RTL |
| Device contract | `contracts/` | `mqtt/device-control-plane-v2.md`, `api/locker-device-v2-addendum-merchant-lockers.md` (firmware is a separate repository) |
| Plan, parity, QA | `docs/PLAN.md`, `docs/oto-reference/`, `docs/oto-parity/` | decisions, tracker, gap tickets, QA report |

Order flow: store order (Salla/Zid webhook, reconcile backfill) -> `ChannelOrder` -> draft shipment ("Ready to process" when the data is complete) -> shipping rule (optional) -> ship (quote, wallet charge, booking job) -> label + pickup -> carrier tracking (webhook or poll) -> normalised status -> tabs and counts -> push-back to the store -> customer notices. Lockers: drop-off QR -> door -> "At locker" -> pickup QR -> Delivered.

## 2. Switches that must stay OFF until the owner approves

Platform settings (admin, `platform_core` settings registry) and environment variables. Nothing here is turned on by the code or by agents.

| Name | Controls | Default |
|---|---|---|
| `shipping.wallet_topup_enabled` | merchant wallet top-up checkout | OFF |
| `shipping.merchant_wallet_charges_enabled` | charging the wallet when a shipment is shipped | OFF |
| `shipping.cod_enabled`, `shipping.cod_payouts_enabled` | cash on delivery records and payouts | OFF |
| `shipping.claims_payouts_enabled` | paying carrier-loss claims | OFF |
| `shipping.channel_pushback_enabled` | writing AWB, tracking and status back to the store | OFF |
| `shipping.auto_ship_enabled` | platform switch for automatic shipping (the merchant also has its own switch) | OFF |
| `shipping.auto_ship_fallbacks_enabled` | next carrier after a refused booking, rebook after a carrier cancel (needs auto-ship ON) | OFF |
| `shipping.return_links_enabled` | customer return-request links | OFF |
| `carriers.aramex.live_confirmed` | allows Aramex production calls. Owner only. Needs `ARAMEX_ENVIRONMENT=live`, live credentials, live host and a PRODUCTION carrier account | OFF |
| `billing.usage_billing_enabled` | per-shipment usage billing | OFF |
| `QBOX_DEVICES_REMOTE_OPEN_ENABLED` | remote door opening from the panel on real lockers | false |

Rule: a sandbox shipment (non-PRODUCTION carrier account of a real carrier) never touches the wallet, ledger, ZATCA, COD or reports.

## 3. Environment names (values live in the secret store, never in git)

Backend, by area (see `.env.example` for the full list and comments):
- Salla: `SALLA_AUTH_MODE` (`easy` | `oauth`), `SALLA_SHIPMENT_COST_UNIT` (`sar` | `halala`; unconfirmed, see section 6), client id/secret and `SALLA_WEBHOOK_SECRET`.
- Channel token encryption: `CHANNEL_TOKEN_ENCRYPTION_KEYS` (also seals merchant webhook signing secrets).
- Aramex: `ARAMEX_ENVIRONMENT`, `ARAMEX_*` credentials and host. UAT host is `ws.uat.aramex.net`.
- Lockers: `QBOX_LOCKER_CODE_KEY`, `QBOX_CUSTOMER_MESSAGE_PROVIDER` (`log` until SMS/WhatsApp is contracted).
- Devices: `QBOX_COMMAND_SIGNING_KEY` (Ed25519 seed), `QBOX_COMMAND_SIGNING_KID`, `QBOX_COMMAND_KEYSET_EXTRA`, `QBOX_MEDIAMTX_PUBLISH_URL`, `QBOX_MEDIAMTX_PUBLIC_URL`.
- Timezone: run the backend gate and the ZATCA SDK with `TZ=Asia/Riyadh`.
- Merchant webhooks: `MERCHANT_WEBHOOKS_ALLOW_HTTP` (local development only, never production).
Panel: `NEXT_PUBLIC_API_BASE_URL` at build time (the static export calls that origin; a local test build must point at the local backend).

## 4. Daily operations

- **Health:** `/health/live`, `/health/ready`; 0 pending migrations; web, worker and beat logs quiet.
- **Queues:** the outbox (`shipping.outbox`) carries bookings, label fetches, channel push-back, merchant webhook deliveries, async imports and report generation. Dead letters: ops tasks list in the superadmin panel, and the merchant's "Sync health" page for channel push-back.
- **Ops tasks** (superadmin > Shipping operations): `PENDING_MANUAL` (carrier cancel, unknown booking outcome), `REASSIGN_PICKUP` (parcel not collected in time). An unknown booking outcome is never retried blindly: reconcile in the carrier portal, then resolve the task.
- **Wallet and ledger:** ledger entries are immutable; a refund is a new entry. Money is in halalas.
- **Carrier tracking:** webhook plus polling. A carrier "attempt failed" scan puts the shipment On hold and lists it under Customer service.
- **Beat jobs of note:** expire command timeouts (every 30 s, also stops idle live streams), device history cleanup (daily), `shipping.flag_unpicked_auto_shipments` (hourly), channel reconcile (nightly).

## 5. Local development and tests (8 GB laptop rules)

- One heavy job at a time. Backend tests: `manage.py test <labels> --parallel 1 --keepdb` against a throwaway Postgres and Redis with `DJANGO_ENV=test`. The first run migrates (about 4 minutes); reruns take seconds. Never run the full suite or the full gates locally: CI runs both on every push to `feature/**`.
- Fast gate locally: `QG_FAST=1 scripts/quality_gate.sh` (ruff, format of changed files, migrations, OpenAPI warning count against baseline, migration round trip, ZATCA self-test).
- Ratchets (`scripts/standards/run.sh sizes|complexity|imports|endpoints`): file size, complexity, import contracts, endpoint snapshot. Never raise a limit; regenerate the snapshot with `manage.py endpoint_snapshot --write` and review the diff.
- Never run test suites on the production VPS (CPU cap, outage on 2026-10-05).
- Panel: `vitest run <files>`, one `next build`, one Playwright spec at a time. Never start a panel dev server that proxies to production; never use ports 3000-3003 (the owner's).

Simulators:
- Salla webhooks: `manage.py salla_simulate_webhook <event> --merchant <id> --order-id <n> --times <k> [--dry-run]` (signs with the configured secret; replays must be idempotent).
- Device and locker: `manage.py qbox_simulate_device ...` (scan, door, full cycle, and the v2 actions: announce, telemetry, alert, commands, Wi-Fi outcomes `ok|fail|silent`, stream). In tests the simulator calls the same services the endpoints call.
- Aramex: `manage.py aramex_sandbox_smoke [--record DIR] [--yes]` against UAT only (rate, create, label with the 9201 to 9729 fallback, track, pickup, cities).

## 6. Integrations

**Salla** (checklist: `Qbox-Backend/docs/integrations/salla-partner-checklist.md`): Easy Mode app; scopes `orders.read_write`, `shipping.read_write`, `products.read`, `webhooks.read_write`, `offline_access`; webhook URL `<API>/api/v1/integrations/salla/webhooks/` with signature strategy; store events `order.created`, `order.updated`, `order.status.updated`, `order.cancelled`, `order.refunded`, shipment and shipment-return events. Test only on a demo store; a real store gets read-only sync. Open: the unit of the shipment `cost` field (confirm on the demo store before turning push-back on).

**Zid:** orders, webhooks, status push-back with comments. Delivery options are not built (no public API found).

**Aramex:** UAT is unreachable from the VPS (69.62.125.223) and from the development laptop until Aramex adds the IP allowlist. Until then only the local fake server is used and response shapes are unverified. When reachable: run the smoke test, record scrubbed fixtures, replace the constructed ones, run the full end-to-end. Never use the production endpoint with test credentials; never retry a booking blindly. Aramex has no cancel call: cancel is an ops task plus a wallet refund.

## 7. Lockers and devices

- Drop-off, pickup and retrieve codes are `QL1` (HMAC, verified online only), single use, bound to device, purpose and shipment, 72 h pickup window, revoked on cancel, expiry or return. Refused scans lock the device after repeated failures and open an incident on reuse.
- The QBox locker has one door: one order at a time. A box above 450 x 450 x 550 mm is refused.
- Devices page: telemetry (30 days full resolution, hourly averages for a year), alerts, signed commands, Wi-Fi change with rollback, live view (on-demand publish to MediaMTX, WebRTC, two viewers per camera, nothing recorded).
- **EMQX v2 rules** (generated by the backend; apply by deploying, then run `manage.py bootstrap_mqtt_users` once. EMQX reads `mqtt_acl` from PostgreSQL, so no broker restart; a connected device keeps its cached ACL until it reconnects). Everything else stays denied (`authorization.no_match = deny`); v1 rules are unchanged.

  | Who | Action | Topic under `qbox/v2/devices/` | Retain |
  |---|---|---|---|
  | each device (its own `{uid}` only) | publish | `{uid}/telemetry`, `{uid}/events/connectivity`, `{uid}/events/camera`, `{uid}/events/device`, `{uid}/wifi/scan-result`, `{uid}/command-ack` | 0 |
  | each device | subscribe | `{uid}/commands`, `{uid}/configuration` | n/a |
  | `mqtt-publisher` | publish | `+/commands` (retain 0), `+/configuration` (retain 1) | per row |
  | `mqtt-consumer` | subscribe | `+/telemetry`, `+/events/+`, `+/wifi/scan-result`, `+/command-ack` | n/a |

  Optional hardening: `listeners.ssl.default.peer_cert_as_username = cn` in `emqx.conf`. Confirm on a test broker that `retain = 1` in a PostgreSQL ACL row means "retained publishes only" before the first real configuration publish.
- Firmware work list: `docs/oto-parity/FIRMWARE-TODO.md`.

## 8. Incident quick reference

| Symptom | First checks |
|---|---|
| Orders not arriving from Salla | merchant Sync health page; webhook inbox rows (status FAILED/PENDING); reconcile run; token refresh state |
| Shipment stuck in Booking | outbox dead letters; carrier call log (`CarrierApiCall`, secrets redacted); ops task `PENDING_MANUAL` means unknown outcome: do not re-ship |
| Wallet balance looks wrong | ledger entries for the shipment; a refund is a separate entry; check for BOOKING_FAILED auto-refund |
| Locker door will not open | scan log (merchant Devices > Activity or `merchant-devices/{id}/scans/`), lockout state, device online, command history |
| Device offline | last telemetry time; connectivity events; broker connection; Wi-Fi command history (a failed change rolls back by itself) |
| Webhook to a merchant failing | `merchant-api/webhooks/{id}/deliveries/`; the URL must be public https; 8 attempts with backoff then dead letter |

## 9. Open items (owner or engineering)

- Staging choice for the VPS (`docs/DEPLOY-DEV.md`); the Salla demo-store run depends on it.
- Aramex UAT allowlist.
- Apply the v2 EMQX rules (section 7) on a test broker first.
- Merchant 2FA: design note `Qbox-Backend/docs/security/merchant-2fa-design.md` waits for the owner's three answers (the auth app has no second factor today).
- HLS fallback for live view in Chrome/Firefox needs the `hls.js` package.
- Confirm Salla/Zid item tax and total field names and the Salla export column headers against real data.
