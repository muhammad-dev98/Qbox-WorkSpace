# OTO-parity QA report (stream F)

Date 2026-10-28. Branch `oto/f-qa` in both worktrees (`.worktrees/oto-f-qa-be`, `.worktrees/oto-f-qa-fe`), cut from the `feature/oto-parity` head. Nothing was pushed or merged. No VPS, backend.qbox.sa, real store, OTO or Aramex production was touched.

## 1. Commits (stream F, not pushed)

Backend (`oto/f-qa`)
- `4d7f7ff7` test(lockers): merchant-locker brief end to end on the simulator (`shipping/tests/test_locker_e2e_brief.py`)
- `0ce6b369` test(devices): merchant Devices brief on the control-plane simulator (`hardware_devices/tests/test_devices_e2e_brief.py`)
- `32ad4531` test(channels+shipping): Salla through Aramex (fake server), push-back, cancel, store return through `merchant_returns` (`shipping/tests/test_salla_aramex_return_e2e.py`)
- `479f2b28` same file: the reverse parcel never rewrites the store's delivery push-back

Panels (`oto/f-qa`)
- `eb43c92` test(merchant-panel): customers tabs spec (CI fix)
- `a85846c` test(merchant-panel): full-stack OTO smoke `e2e-fullstack/oto-smoke.spec.ts`

## 2. CI failures on `feature/oto-parity`

| Run | Failure | Cause | Status |
|---|---|---|---|
| Panels 40642381402, "Merchant panel screenshots" | `e2e-screenshots/customers.spec.ts:166` "the tabs: All, Direct and From sales channels" timed out (180 s) in `locator.click`, "element is outside of the viewport" | `page.getByRole("tab").nth(index)` matched the sidebar's Main/Settings switch (`NavTabs`, also `role="tab"`), which is first in the DOM and hidden off-screen at the phone viewport. Test-side. | Fixed in `eb43c92`: tabs are taken from `getByTestId("customers-v2").getByRole("tablist")`, count asserted (3), `aria-selected` asserted after the click. The same checks as before, plus two. Run locally: 12/12 pass in the file. The other 141 screenshot tests passed in CI. |
| Backend 40647734817 | `ruff format --check` on accounts/membership.py, devices_telemetry/models.py, hardware_devices/tasks/cleanup.py, hardware_devices/tasks/commands.py, mqtt_consumer/app.py, shipping/management/commands/qbox_simulate_device.py | Format drift in files owned by stream E (files changed since 715f28fd). Not touched by F (another stream's files). | The later run 40649763453 got past the format step, so the lead formatted them (`cbc23261`). |
| Backend 40649763453 (head `ebb991fe`) | One failure in the full suite: `platform_core.tests.test_state_machines.NoStatusWritesOutsideMachinesTests.test_registered_status_fields_change_only_through_machines`. 3505 tests, 1 failure. | **Product bug, stream B**: see P1 below. Reproduced locally (1 test, 0.7 s). | Open, needs B. |
| Backend 40639711111 | older, superseded by later runs | | |

The full backend suite took 3371 s in run 40649763453 (1 h 14 min job time): a risk for the push queue.

## 3. Product bugs found

**P1 (stream B, blocks backend CI).** `shipping/services/merchant_returns.py` writes the registered status field of `ReturnRequest` with `QuerySet.update()` outside the state machine at six places: lines 222, 247, 263, 289, 291, 293 (`approve`, `reject`, `complete`, `on_shipment_transition`). The ratchet test in `platform_core/tests/test_state_machines.py:80` lists them. Repro: `btest.sh f platform_core.tests.test_state_machines.NoStatusWritesOutsideMachinesTests`. Fix: register a `ReturnRequest` machine and go through `StateMachine.transition`, or (only with the lead's agreement) add `merchant_returns.py` to the test's allow-list with a reason. Not fixed by F: more than a tiny change and it is B's file.

**P2 (stream C, low).** A store order cancelled in Salla (`order.cancelled`) for an order that never had a store-side shipment record queues a `cancelled` push-back that can never succeed: `sales_channels/adapters/salla_sync.py:221` raises "The store has no shipment for this order to update." (non-transient), the task goes `DEAD` and logs `channel_push_dead_letter` (error level). Seen in `test_salla_aramex_return_e2e` for order 820002. Expected for Salla's model (the store creates the shipment record), but the dead letter will show up in the merchant's Sync health page for every store-cancelled order. Suggest C treats "no store shipment" on a `cancelled` stage as done (skip), not dead. Asserted in the test only as "the delivery push-back of the other order is unchanged".

**P3 (stream D/E, observation).** With the demo merchant on a cancelled subscription, every premium page (Home included) shows the "Subscription required" gate; the shipments, devices and dashboard pages are unreachable. This is by design, but the full-stack smoke needs an active subscription row (seed step 3).

No bug was found in the locker, devices or Salla/Aramex flows themselves: every assertion in the new modules passed on first or second run, and the only failure on the Salla/Aramex run was a wrong test expectation (the reverse parcel must be booked and tracked before the request becomes `RETURNED`; fixed in the test).

## 4. Tests added and results

All backend runs: `…/scratchpad/btest.sh f <labels>` (database `qbox_test_f`, `--keepdb --parallel 1`).

| Task | Command | Result |
|---|---|---|
| 2 Locker brief | `btest.sh f shipping.tests.test_locker_e2e_brief` | 4 tests, OK |
| 3 Devices | `btest.sh f hardware_devices.tests.test_devices_e2e_brief` | 3 tests, OK |
| 4 Salla + Aramex + return | `btest.sh f shipping.tests.test_salla_aramex_return_e2e` | 1 test, OK (run 3 times while editing) |
| CI repro | `btest.sh f platform_core.tests.test_state_machines.NoStatusWritesOutsideMachinesTests` | 1 failure (P1) |
| 1 Panels CI | `playwright test -c playwright.screenshots.config.ts e2e-screenshots/customers.spec.ts` (heavy lock, after `pnpm build`) | 12 passed |
| 5 Full-stack | see section 6 | 2 passed (en, ar) |

`ruff check` and `ruff format --check` pass on every file added. I did not run the full gates (CI does).

### Task 2: locker brief (`shipping/tests/test_locker_e2e_brief.py`)
`LockerBriefJourneyTests.test_salla_locker_order_from_draft_to_collected_and_pushed_back` reads like the brief: Salla order with locker delivery -> draft (delivery method `QBOX_LOCKER`) -> send to locker (door reserved, DROPOFF code) -> drop-off scanned over the device HTTP endpoint (one `LOCK_UNLOCK`, component `door`, purpose DELIVERY, status unchanged) -> OPEN, CLOSED -> `DELIVERED_TO_QBOX`, row `at_locker` true in the Delivered tab, PICKUP code issued -> customer message through the `log` provider (outbox run, log line "not sent: no provider", `CUSTOMER_NOTICE_SKIPPED`, the code never in the log) -> pickup page 200 -> pickup scanned (COLLECTION) -> open, close (a repeated CLOSED event changes nothing) -> `COLLECTED`, door free, exactly two unlocks, two UNLOCK scan rows -> push-back stages `created, delivering, delivered`, pickup page 404 once used.

Added refusals (not elsewhere): reship (old code stays REVOKED after the cancel, after the reship and after the new code; new code works), the device's own `DOOR_LEFT_OPEN` event (one alert and one incident, then the sweep adds none), uncollected after 73 h (row moves to the Returned tab, `at_locker` false, pickup page 404, code REVOKED). The module docstring holds the map of every other refusal to its existing test (malformed, wrong locker, wrong purpose, wrong compartment, expired, used + reuse incident, revoked by cancel/replace/return/failed unlock, door busy, lockout, door left open sweep, 72 h return, one order per door, too large).

### Task 3: devices (`hardware_devices/tests/test_devices_e2e_brief.py`)
One run through the merchant API against `SimulatedDevice`: telemetry ingest -> list, detail, history; `device.firmware_info` and `device.reboot` signed, verified with the published keyset, acked (reboot `in_progress` then `succeeded`, a new `boot_id`, telemetry accepted after it); Wi-Fi scan; set credentials `fail` (status `failed`, telemetry still shows the old SSID: rolled back), `silent` (`timed_out` after expiry + sweep) and `ok` (new SSID in the list); remote open as the owner with `QBOX_DEVICES_REMOTE_OPEN_ENABLED=True` for this test only (reference signed with the command, opening `CLOSED`); live session create (signed `stream.start`), renew, release (signed `stream.stop`). Added gap tests: a command altered after signing is `rejected` with `BAD_SIGNATURE` and the device never reboots; a renewed viewer outlives the 120 s token but not the 600 s hard limit (`STREAM_ENDED`). Two-viewer limit, idle stop, permissions etc. are already in `test_merchant_devices_api.py` (listed in the docstring).

### Task 4: Salla (`shipping/tests/test_salla_aramex_return_e2e.py`)
Reuses `SallaFlowBase` (local fake Salla store, signed simulator webhooks, each delivered three times) and the fake Aramex server of `test_auto_fulfilment_e2e` (live guard satisfied with fake credentials, `ARAMEX_LIVE_BASE_URL` = local fake; the setting is turned on in the test DB only). Flow: install -> backfill -> `order.created` -> drafts -> `shipment.creating` -> ship (the same Idempotency-Key twice: one booking, wallet charged once at the quoted price) -> poll tracking to Delivered -> pushes to the store shipment exactly `created, shipped, delivering, delivered`, each with the AWB and tracking link, none repeated on a second poll -> `order.cancelled` cancels the other draft -> the store's return webhook reaches the real `create_return_from_channel` (one `ReturnRequest`, source CHANNEL, approval PENDING, in the `in_progress` Returns tab) -> approve twice (one reverse shipment) -> reverse parcel booked with Aramex and tracked back -> request `RETURNED`, in the `returned` tab -> replaying the return webhook creates nothing; two bookings in total, ledger balanced, no webhook failed or pending. `test_salla_flow.py` already covered install/backfill/cancel/replay and is not duplicated.

## 5. Full-stack Playwright smoke (task 5)

`apps/merchant-panel/e2e-fullstack/oto-smoke.spec.ts`, English and Arabic. Steps: login (email + password + emailed code) -> Home -> Shipments (all eight tabs click through with a 200 list each; the Currently shipping count equals the backend's `meta.counts`) -> Ship now (parcel step, then the carrier offers; closed before anything is booked) -> Returns (a row) -> Performance dashboard -> Devices list (the simulator locker) and its detail (shows the telemetry SSID) -> Settings > API keys: create; the secret is shown once and is absent after a reload.

Guards: the spec skips unless `QBOX_E2E_MERCHANT_URL` etc. are set; the existing `WSGIServer` header check is kept; added a route guard that aborts any request not to localhost/127.0.0.1 and fails the test if one was attempted (only the flag CDN image is tolerated). This guard found a real trap: a static export built **without** `NEXT_PUBLIC_API_BASE_URL` calls `https://backend.qbox.sa` directly, bypassing the SPA server's proxy (the first two runs failed that way, the request was blocked on this machine). The build for this run uses `NEXT_PUBLIC_API_BASE_URL=http://127.0.0.1:8011`, as `scripts/quality_gate.sh` does.

Recipe (everything local; ports 8011 and 3021, never 3000-3003; a database `qbox_e2e_f` on the test Postgres 55433; Redis 56380):

```sh
# env file: copy env.oto-f, DB_NAME=qbox_e2e_f, QBOX_SIMULATION_ENABLED=true, CORS_ALLOWED_ORIGINS=http://127.0.0.1:3021
docker exec qbx-oto-pg psql -U qbox_test -d postgres -c "CREATE DATABASE qbox_e2e_f;"
export DJANGO_ENV=test DJANGO_ENV_FILE=<env file> QBOX_LOCAL_DEMO=1 TZ=Asia/Riyadh
venv/bin/python manage.py migrate --noinput
venv/bin/python manage.py seed_integrations_demo        # demo.merchant@qbox.local / Demo-Pass-12345
venv/bin/python manage.py shell -c "exec(open('docs/oto-parity/qa/seed_1_base.py').read())"          # fake carrier, wallet, 6 shipments, a simulator locker with telemetry
venv/bin/python manage.py shell -c "exec(open('docs/oto-parity/qa/seed_2_ship.py').read())"          # one in transit, one delivered + a return
venv/bin/python manage.py shell -c "exec(open('docs/oto-parity/qa/seed_3_subscription.py').read())"  # active subscription (else the premium gate hides every page)
cd apps/merchant-panel && NEXT_PUBLIC_API_BASE_URL=http://127.0.0.1:8011 heavy.sh pnpm build         # its own lock slice
heavy.sh docs/oto-parity/qa/run_fullstack_smoke.sh   # starts runserver :8011 + serve-spa :3021 (QBOX_SPA_API_ORIGIN), runs the spec, stops both (15 min cap)
```

Seed scripts refuse to run unless `QBOX_LOCAL_DEMO=1`, the database name is `qbox_e2e_f` and the host is local. Paths in `run_fullstack_smoke.sh` use `$SCRATCH` and the worktree names of this run; adjust them. `curl -sI http://127.0.0.1:3021/api/v1/merchants/kyb/configuration/` returned `server: WSGIServer/0.2 CPython/3.12.3` (Django, not nginx).

Result: 2 passed (en 37.7 s, ar 34.6 s). Servers stopped, ports 3021 and 8011 free afterwards.

A process note: my first full-stack script left its SPA server (pid 355909) running after I stopped the task, and it kept holding the machine-wide lock for about 74 minutes (the coordinator flagged it). It was killed; the script now starts each server with `exec`, traps TERM/INT, and caps the Playwright run at 15 min. Later runs and the rebuild were done as short separate lock slices.

## 6. Not tested, and why

- **Aramex UAT / production**: nothing here reaches Aramex. The adapter is exercised against a local fake that mirrors the shapes in the code, so response-shape differences in real Aramex (per the memory note "response shapes unverified"), real label PDFs, pickup scheduling and COD settlement are unverified. Needs the Aramex UAT IP allowlist and credentials.
- **Salla**: only the local fake store with scrubbed documentation-shaped fixtures. Real OAuth, real webhook signing secret, Salla's real rate limits and field variations, and `shipment.creating` timing are unverified; the Salla demo store needs staging (public HTTPS callback URL).
- **Zid**: not in scope here (`test_zid_flow.py` exists).
- **Real hardware**: the locker is the in-process simulator, which calls the same services as the device endpoints. Not covered: mTLS handshake, the real MQTT broker (emqx is up locally but no broker path was driven; the simulator publishes straight into the consumer handler), real Ed25519 verification on firmware, QR v4 read distance from a phone screen (contract A1-Q1), door sensor and lock feedback (A1-Q2), the real inner size of the door (A1-Q3), Wi-Fi switching and rollback on a real radio, real MediaMTX/WebRTC video (`publish_media` was off), `door.remote_open` on a lock.
- **SMS / WhatsApp / email delivery**: only the `log` provider (default) and a fake provider in existing tests; no real message is sent.
- **Money providers**: Moyasar and wallet top-up are not in these flows.
- **Full backend suite and full panel gates**: left to CI (not run locally by rule). The vitest unit suite and `tsc` were not run on the panel worktree; only the customers spec and the full-stack smoke were.
- **Not covered in the full-stack smoke**: actually booking a shipment from the panel (it stops at the offers table so no wallet money is spent), CSV import, the Settings menus other than API keys, dark theme and the phone viewport (the screenshot suite covers those with mocked APIs).
- **Parallelism**: the new tests were run with `--parallel 1` only.
