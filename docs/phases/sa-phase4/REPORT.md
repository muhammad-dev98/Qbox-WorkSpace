# Super admin Phase 4: QBox fleet and field (M10, M11)

Deployed by hand 2026-11-17. Backend commit 57cdd611, panel release f0f6654-p4c. Production database backed up first (`/root/backups/manual/phase4-*.dump`, 14.6 MB).

## What staff can do now
| Area | Where | What it does |
|---|---|---|
| Fleet list | Super admin > QBOXES > Fleet | Every QBox with state (online, offline, never seen, out of service), merchant, software version, last signal, compartments in use, open alerts. Search, filters (state, merchant, software, alerts), server paging, CSV export (audited). Summary strip: online rate, offline, alerts, compartment utilisation. Software versions are counted so a stale box is visible. |
| One QBox | Fleet > a QBox | Health (signal, temperature, memory, disk), signal share of the last 7 days, compartments, door / tamper / camera events, alerts, commands history, linked repair cases and installations. |
| Remote commands | QBox page | Restart, or open the door once (maintenance). Needs a reason of 10+ characters, an online QBox, and the switch `fleet.remote_commands_enabled` (OFF). Goes through the existing command path (conflict checks, expiry, acknowledgement). Audited. |
| Compartments | QBox page | Take a compartment out of service or put it back, with a reason; audited; status recomputed by the existing compartment rules. |
| Offline watch | background task every 2 minutes | When `fleet.watch_enabled` (OFF) is on: an active QBox with no signal for `fleet.offline_minutes` (15) gets an alert and one repair case (kind QBox maintenance, linked to the device and its merchant); when it is back, both close. One outage never makes two cases. |
| Repair and return | QBox page, Field work | "Open repair case" and "Return (RMA)" open a case on the cases engine, linked to the device and merchant, visible in Support desk and My queue. |
| Field work | Super admin > QBOXES > Field work | Installations (status, merchant, site, scheduled date, technician, overdue and unscheduled flags), repair and return cases, and QBox stock by state from the factory inventory. |

New switches (both in Platform operations > Feature switches, default OFF): fleet watch, fleet remote commands.

## Verification
- Targeted tests on the VPS: `superadmins.tests.test_phase4` 9 of 9 OK (list and states, retired boxes, versions, CSV export, permissions, detail, compartment service, command refusal and send, repair/RMA case, watcher open and close, installations/stock). Route policy, retired routes and access gate passed in the same run before the final two small fixes (CSV chunking, error message).
- Browser on production (reading the page): Fleet list shows the one QBox (offline since 18 Oct) with summary; the QBox page shows health, 0% signal over 7 days, compartment, tabs for events, alerts, commands (15), repairs and installations; the compartment action refuses a short reason with the message; Field work shows installations (0 open, 2 completed), repairs (0) and stock (1 QBox, active).
- `e2e-prod/prod-superadmin-phase4.spec.ts` passed on production with the test super admin; `e2e-superadmin` confirmed OFF afterwards.
- Bugs found by the tests and fixed before sign-off: CSV export crashed (prefetch needs a chunk size); a refused reason showed a generic message.

## Not done or re-scoped (and why)
- **Exit scenario on production** ("unplug a test locker, case appears, merchant sees it offline, repair closes the case"): production has one QBox, the owner's. The watcher and the case open/close are proven by the tests on the VPS, but it has not been run against production because that would open a case on the owner's real device. Turn on `fleet.watch_enabled` when you want it live; the real QBox is already offline, so it would open one case immediately.
- **Staged firmware rollout with stop and rollback:** the devices have no firmware-update command (only unlock, alarm, reboot and test run). Built instead: software version counts and a version filter. The staged rollout belongs after the device software gains an update command.
- **Map view, camera clips, per-site uptime reports:** not built; the list, page and CSV cover the Phase 4 operations need. Candidates for a later pass.
- **Merchant notice for planned downtime and "which parcel is in which compartment":** the merchant panel reads the same device records, but no new merchant screens were added in this phase. The repair case opened by the watcher is internal (not shown to the merchant).
- **Spare parts (screens, locks, modems) and technician scheduling:** only whole-QBox stock exists in the platform; scheduling and technician work stay in the factory panel (Field work shows it read-only). Courier and driver management for locker custody is not part of the current product (drivers were retired).
- Arabic for the new screens is in; the remote-command labels come from the server in English.
