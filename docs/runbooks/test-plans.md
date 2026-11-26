# Test plans (factory and installation)

Written 2026-11-23. Plans are built by a factory admin in the Factory Panel (Testing > Test plans). Nothing is seeded or created on the server for them.

* Two kinds: **FACTORY** (bench qualification; the Factory Panel and Factory Station run it) and **INSTALLATION** (commissioning at the customer's site; the technician's installation flow runs it).
  The kind follows `TestProfile.is_field_commissioning` (no schema change). `DIAGNOSTIC` plans (Components page) are internal and not built by hand.
* Build: the admin picks components and software checks, orders them (up/down), and sets per test: required, timeout, what happens on failure. A factory plan is made of test codes; an installation
  plan is made of installation steps (`GET /factory/test-step-types/?kind=INSTALLATION`), each run as its mapped test and tagged `parameters.installation_step_type`.
  The installation flow itself needs the identity check first (the QR scan opens the installation) and the handover last (completed through its own handover step): the builder enforces only these two.
* One plan per kind is **active** (`POST /factory/test-profiles/<id>/activate/`, audited as `test_profile.activated`). Activating switches the other plans of that kind off. A draft cannot be activated.
  The installation flow runs the active installation plan (newest published version); installations in progress keep the plan they started with. The old built-in plan is only the fallback while none is active.
  The factory run picker lists active FACTORY plans; a factory run refuses an installation plan.
* The built-in plans (`QBOX_FACTORY_TEST_V1`, `QBOX_INSTALLATION_TEST_V1`) were created by old migrations and stay as ordinary plans an admin can replace.

## Factory plan v2 (2026-11-24)

One factory plan only. v2 has 45 tests: after the Wi-Fi checks and BLE_CONTROLLER_CHECK come WIFI_FORGET (forgets ALL saved Wi-Fi), BLE_ADVERTISING, then the four Factory Station steps BLE_CONNECT, BLE_AUTHORIZE, WIFI_SCAN_BLE, WIFI_PROVISION_BLE (the board joins Wi-Fi again over Bluetooth), then MQTT onward. The QUALITY_APPROVED gate still requires the four BLE results.
The board advertises over Bluetooth only when it is fully offline AND has no saved Wi-Fi (`ConnectivityManager.ensure_ble_matches_connectivity`). A board that merely lost a saved network keeps retrying it and does not open Bluetooth.
A device already in Quality Review cannot start a new run (lifecycle allows runs from Testing only): it needs a Quality Failed decision first, then the run walks Repair Required, Retesting, Testing by itself.

## Plans after 2026-11-24 (offline-first installation)

* **Installation plan v2 (18 steps), built for a board that arrives offline:** DEVICE_IDENTITY (scan the label), BLE_CONNECT, BLE_AUTHORIZE, WIFI_SCAN and WIFI_PROVISION over Bluetooth, WIFI_CONNECTED, NETWORK_INTERNET_VERIFIED, POWER_VERIFIED (heartbeat), MQTT_VERIFIED, TELEMETRY_VERIFIED, both cameras, red LED, green LED, buzzer, INTEGRATED_SYSTEM_VERIFIED, FINAL_INSTALLATION_INSPECTION, HANDOVER. Only parts the PCB has: no lock, lock feedback, relay or Ethernet steps.
* **Factory plan v3 (46 steps):** v2 plus a last WIFI_FORGET, so the board leaves the factory with no saved Wi-Fi and advertises Bluetooth for the installer. (The Bluetooth rule: the board advertises only when it is offline AND has no saved network.)
* Documents (Iqama / work permit) are no longer required: `TECHNICIAN_DOCUMENTS_REQUIRED=false` in `.env.development`; the panel and the app no longer show them.
