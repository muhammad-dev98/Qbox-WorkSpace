# QBox MQTT Device Control Plane v2 (merchant devices: telemetry, commands, Wi-Fi, streams)

| | |
|---|---|
| Status | **FROZEN for backend and simulator work, 2026-10-28.** Firmware: not started; the hardware team reviews §11 before firmware work. |
| Extends | `mqtt/device-control-plane-v1.md` (namespace, envelope), `connectivity/v1.md` (states, reasons, ack statuses), `camera/live-streaming-v1.md` (camera inventory/streams), `api/locker-device-v1.md` + `api/locker-device-v2-addendum-merchant-lockers.md` (scan and door flow) |
| Backend owner | Qbox-Backend (`hardware_devices`, `cameras`, `devices_telemetry`) |
| Device owner | qbox-hardware (MQTT client, network manager, camera agent, locker agent) |
| Compatibility | v1 topics and messages are unchanged and stay supported. v2 is used only with devices that announce it (§2). |

```text
Repository:         contracts/ (workspace). Implemented separately in Qbox-Backend and qbox-hardware.
Ownership:          Backend = authorization, command signing, state, audit, viewer tokens. Hardware = execution, sensing, streaming.
Reason:             merchant Devices section (telemetry, live cameras, Wi-Fi change with rollback, remote commands).
Contract involved:  MQTT v1, connectivity v1, camera v1, locker-device v1 + addendum A1.
Expected interface: MQTT topics under qbox/v2/devices/{device_uid}/..., signed commands with ack + timeout.
```

## 1. What stays where

| Flow | Transport | Defined in |
|---|---|---|
| QR scan validation (drop-off, pickup, retrieve) | HTTPS mTLS `POST /api/v1/shipments/portal/device/scan/` (online only) | addendum A1 §5. **Not** on MQTT: a scan needs a synchronous answer. |
| Door events that move a parcel (`OPEN_CONFIRMED`, `CLOSED_CONFIRMED`, `OPEN_FAILED`, `DOOR_LEFT_OPEN`) | HTTPS mTLS `POST /api/v1/shipments/portal/device/door-events/` | addendum A1 §5 step 5 |
| Telemetry, door/lock *state*, Wi-Fi scan list, connectivity, command acks, stream state | MQTT v2 (this document) | §3 to §8 |
| Camera media | device → MediaMTX (RTSP/SRT ingest with a per-device publish credential) → WebRTC (WHEP) to the browser, HLS fallback | camera v1, §8 |

The MQTT `door` state in telemetry is informative (for the Devices page). Only the HTTPS door events change shipments.

## 2. Version negotiation

- The device adds `"control_plane_versions": [1, 2]` to its v1 heartbeat `payload.capabilities` (additive field).
- The backend uses v2 topics only for a device whose latest heartbeat lists `2`. Otherwise the Devices page shows "update firmware" for v2-only features (Wi-Fi change, stream start/stop, signed commands).
- Topic prefix: `qbox/v2/devices/{device_uid}/`. ACLs: a device may publish and subscribe only under its own `{device_uid}` (EMQX ACL by certificate CN, same as v1).

## 3. Envelope (all v2 messages)

```json
{
  "message_id": "6f0c…uuid",
  "device_uid": "QBOX-A1B2C3",
  "message_type": "telemetry.report",
  "timestamp": "2026-10-28T09:00:00Z",
  "clock_synced": true,
  "schema_version": 2,
  "boot_id": "uuid, new per boot",
  "seq": 4182,
  "payload": {}
}
```

- `seq` increases by 1 per message within a `boot_id`. The backend drops a message whose `(boot_id, seq)` it has already stored (QoS 1 redelivery) and never uses `seq` for ordering across boots.
- Unknown fields are ignored by both sides. Max message size 64 KiB.
- `device_uid` must equal the certificate CN; otherwise the backend drops the message and records a security event.

## 4. Topics

| Direction | Topic | QoS | Retained | `message_type` |
|---|---|---|---|---|
| device → backend | `…/telemetry` | 1 | no | `telemetry.report` |
| device → backend | `…/events/connectivity` | 1 | no | `connectivity.state`, `connectivity.event` (connectivity v1 payloads) |
| device → backend | `…/events/camera` | 1 | no | `camera.inventory`, `camera.streams` (camera v1 payloads) |
| device → backend | `…/events/device` | 1 | no | `device.alert` (§5.3) |
| device → backend | `…/wifi/scan-result` | 1 | no | `wifi.scan_result` (§7.2) |
| device → backend | `…/command-ack` | 1 | no | `command.ack` (§6.3) |
| backend → device | `…/commands` | 1 | no | `command.request` (§6) |
| backend → device | `…/configuration` | 1 | **yes** | `configuration.set` (§5.4) |

## 5. Telemetry

### 5.1 `telemetry.report` payload

Sent every `telemetry_interval_s` (default 60, allowed 15 to 900), on boot, and in answer to `telemetry.request`.

```json
{
  "uptime_s": 86400,
  "firmware": {"version": "2.1.0", "build": "2026-10-20.1", "channel": "stable"},
  "network": {
    "interface": "wlan0",
    "ssid": "Shop-WiFi",
    "bssid_hash": "sha256:…",
    "signal_dbm": -58,
    "signal_percent": 78,
    "ipv4": "192.168.1.40",
    "state": "online"
  },
  "system": {"cpu_percent": 12.5, "memory_used_percent": 41.0, "storage_free_mb": 9120, "cpu_temp_c": 52.3, "enclosure_temp_c": 34.1},
  "power": {"source": "mains", "battery_percent": null, "charging": null, "supply_voltage_v": 12.1},
  "compartments": [
    {"index": 0, "component_key": "door", "door": "closed", "lock": "locked", "solenoid": "idle", "occupancy": "occupied"}
  ],
  "cameras": [
    {"camera_uid": "cam_ext", "role": "EXTERNAL", "status": "RUNNING", "fps": 25},
    {"camera_uid": "cam_int", "role": "INTERNAL", "status": "RUNNING", "fps": 15}
  ],
  "errors": [
    {"code": "CAMERA_RESTARTED", "severity": "warning", "message": "external camera pipeline restarted", "at": "2026-10-28T08:55:00Z"}
  ]
}
```

| Field | Values |
|---|---|
| `network.state` | connectivity v1 state values |
| `power.source` | `mains`, `battery`, `ups`, `unknown` |
| `door` | `open`, `closed`, `unknown` |
| `lock` | `locked`, `unlocked`, `unknown` |
| `solenoid` | `idle`, `energised`, `fault`, `unknown` |
| `occupancy` | `empty`, `occupied`, `unknown` (from an internal sensor or camera; `unknown` if the device has none) |
| `errors` | at most 20, newest first, since the previous report; `severity` = connectivity v1 severities |

Any field may be `null` when the device cannot measure it. The SSID is sent in clear only on v2 (the merchant who owns the device configured it); the backend shows it only to the owner's users with `devices.view`.

### 5.2 Backend rules

- Online = a telemetry report or v1 heartbeat within the last `3 × telemetry_interval_s`; otherwise offline (`last_seen_at` shown).
- History is kept 30 days at full resolution, then hourly averages for 1 year (backend retention job).

### 5.3 `device.alert`

```json
{"alert": "DOOR_LEFT_OPEN", "severity": "error", "compartment_index": 0, "details": {"open_for_s": 130}}
```

`alert` values: `DOOR_LEFT_OPEN`, `DOOR_FORCED` (open without an authorised unlock), `TAMPER` (enclosure switch), `POWER_LOST`, `POWER_RESTORED`, `OVERHEAT`, `CAMERA_DOWN`, `STORAGE_LOW`. The backend opens a security incident for `DOOR_FORCED` and `TAMPER` and notifies the merchant for every `error`/`critical` alert.

### 5.4 `configuration.set` (retained)

```json
{"config_version": 7, "telemetry_interval_s": 60, "door_left_open_s": 120, "stream_idle_timeout_s": 300}
```

The device applies a higher `config_version` only, and acknowledges with `command.ack` using `command_id` = `"config-" + config_version`.

## 6. Commands

### 6.1 `command.request` payload

```json
{
  "command_id": "c5e1…uuid",
  "command": "wifi.set_credentials",
  "issued_at": "2026-10-28T09:01:00Z",
  "expires_at": "2026-10-28T09:03:00Z",
  "parameters": {},
  "signature": {"alg": "Ed25519", "kid": "cmd-2026-10", "sig": "base64url(64 bytes)"}
}
```

- **Signed.** `sig` = Ed25519 over the UTF-8 bytes of `"qbox-cmd-v2\n" + device_uid + "\n" + command_id + "\n" + command + "\n" + issued_at + "\n" + expires_at + "\n" + canonical_json(parameters)`, where `canonical_json` = keys sorted, no spaces, UTF-8, no escaping of non-ASCII. Keys are a backend command keyset, separate from token keys, fetched over mTLS from `GET /api/v1/devices/keys/?use=command` (same shape as locker-device v2 §5). The device rejects a command with a bad signature, an unknown `kid`, a `device_uid` that is not its own, or `expires_at` in the past (when `clock_synced`), and acks `rejected` with `error.code` `BAD_SIGNATURE` / `EXPIRED`.
- **Idempotent.** The device keeps the last 500 `command_id`s per boot plus the last 50 across reboots. A repeated `command_id` is acked again with the stored result and never executed twice.
- **Timeout.** The backend marks a command `timed_out` when no final ack (`succeeded`, `failed`, `rejected`) arrives by `expires_at` + 30 s. Default lifetimes: 120 s, and 300 s for `wifi.set_credentials`.

### 6.2 Commands

| `command` | Who may send (backend permission) | `parameters` | Final `result` |
|---|---|---|---|
| `telemetry.request` | `devices.view` | `{}` | `{}` (a `telemetry.report` follows) |
| `device.reboot` | `devices.manage`, UI confirmation | `{"reason": "merchant_request"}` | `{}` acked `in_progress` before reboot; `succeeded` after boot with the same `command_id` |
| `device.firmware_info` | `devices.view` | `{}` | `{"version", "build", "channel", "update_available": null}` |
| `door.remote_open` | merchant **owner** only, confirmation, typed reason, audit | `{"compartment_index": 0, "reason": "text", "authorization_reference": "uuid"}` | `{"door": "open"}`; door events follow over HTTPS with that `authorization_reference` (A1 §5 step 5). Never on a door that holds another customer's parcel unless the reason is `retrieve`. Refused while the locker is in `PORTAL_LOCKED`. |
| `wifi.scan` | `devices.manage` | `{}` | `{}` (a `wifi.scan_result` follows) |
| `wifi.set_credentials` | `devices.manage`, UI confirmation, audit | §7.3 | §7.3 |
| `stream.start` | `devices.stream` | `{"camera_uid": "cam_ext", "session_id": "uuid", "publish_url": "rtsp://media.example:8554", "publish_path": "…", "publish_credential": "…", "max_duration_s": 600}` (`publish_url` = ingest host only, never credentials) | `{"status": "RUNNING"}` |
| `stream.stop` | `devices.stream` or the backend on idle | `{"camera_uid": "cam_ext", "session_id": "uuid"}` | `{"status": "STOPPED"}` |

### 6.3 `command.ack` payload

```json
{"command_id": "c5e1…", "status": "succeeded", "result": {}, "error": null}
```

`status` = connectivity v1 ack statuses (`accepted`, `rejected`, `in_progress`, `succeeded`, `failed`, `timed_out`; the device never sends `timed_out`). `error` = `{"code": "…", "message": "…"}`; codes include `BAD_SIGNATURE`, `EXPIRED`, `UNSUPPORTED`, `BUSY`, `INVALID_PARAMETERS`, `DECRYPT_FAILED`, plus connectivity v1 failure reasons.

## 7. Wi-Fi

### 7.1 Rules

- Credentials are set only by an authenticated merchant user with `devices.manage`, after a confirmation step in the UI. The backend never stores the password in clear and never shows it again: it is sealed for the device (§7.3), sent once, and only a record (SSID, who, when, result) is kept.
- The device keeps the previous working profile until the new one is proven (DHCP + DNS + MQTT connected). Otherwise it rolls back automatically.

### 7.2 `wifi.scan_result` payload

```json
{"command_id": "…", "networks": [{"ssid": "Shop-WiFi", "bssid_hash": "sha256:…", "signal_percent": 78, "security": "wpa2-psk", "band": "2.4GHz", "current": true}]}
```

At most 30 networks, strongest first; hidden SSIDs are left out. `security` values: `open`, `wep`, `wpa-psk`, `wpa2-psk`, `wpa3-sae`, `wpa2-enterprise`, `unknown`. Enterprise networks are listed but not supported for `wifi.set_credentials` in v2.

### 7.3 `wifi.set_credentials`

```json
"parameters": {
  "ssid": "New-WiFi",
  "security": "wpa2-psk",
  "hidden": false,
  "sealed_secret": {"alg": "ECIES-P256-HKDF-SHA256-AES256GCM", "epk": "base64url(65 bytes, uncompressed point)", "iv": "base64url(12)", "ct": "base64url(ciphertext + 16 byte tag)"},
  "rollback_after_s": 90
}
```

- `sealed_secret` is sealed to the public key of the device's **active mTLS certificate** (P-256, from onboarding). HKDF info = `"qbox-wifi-v2" + device_uid + command_id`, AAD = `command_id`. The plaintext is the passphrase only. **UNKNOWN: VERIFY** that onboarding certificates are P-256 (if they are Ed25519/X25519, the alg becomes `ECIES-X25519-HKDF-SHA256-AES256GCM` with a 32-byte `epk`; the backend reads the key type from the certificate).
- The passphrase is redacted from every log on both sides; the backend logs only `ssid` and the result.
- Device steps and acks: `accepted` → `in_progress` (`result.phase`: `connecting`) → either `succeeded` (`result`: `{"ssid", "signal_percent", "ipv4"}`, sent over the new network) or `failed` (`error.code`: a connectivity v1 failure reason, `result.rolled_back`: `true`, sent over the previous network after rollback). If neither arrives by `expires_at` + 30 s, the backend marks the command `timed_out` and shows "the locker did not report back; it returns to the previous network by itself if the new one fails".

## 8. Live streaming

1. A merchant user with `devices.stream` opens a camera. The backend checks the device belongs to the user's merchant, creates a viewer session (`session_id`, viewer token TTL 120 s, renewable while watching, hard limit `max_duration_s` 600), and sends `stream.start` with a one-time MediaMTX publish credential for `publish_path` (`qbox/{device_uid}/{camera_uid}/{session_id}`).
2. The device publishes RTSP (or SRT) to MediaMTX. MediaMTX calls the backend's auth hook for both publish and read (existing `cameras` MediaMTX auth): publish needs the session's credential, read needs a valid viewer token for that path.
3. The browser plays WebRTC through the existing WHEP proxy; HLS (`…/index.m3u8?token=…`) is the fallback when WebRTC fails.
4. The backend sends `stream.stop` when the last viewer leaves, after `stream_idle_timeout_s` with no viewer renewal, or at `max_duration_s`. The device also stops by itself at `max_duration_s` + 30 s.
5. Nothing is recorded. Event clips/snapshots are a later, flag-gated addendum (`devices.event_clips_enabled`, default OFF).
6. Max 2 concurrent viewer sessions per camera; the 3rd gets `409 STREAM_BUSY`.

## 9. Backend REST used by the merchant panel (informative; full shapes in the backend OpenAPI)

`GET /api/v1/merchant-devices/`, `GET /api/v1/merchant-devices/{device_uid}/`, `GET …/telemetry/?metric=&from=&to=&bucket=`, `GET …/alerts/`, `POST …/commands/` (`{"command", "parameters", "confirm": true, "reason"}` + `Idempotency-Key`), `GET …/commands/{command_id}/`, `POST …/wifi/scan/`, `GET …/wifi/networks/`, `POST …/wifi/credentials/` (`{"ssid", "security", "password", "confirm": true}`; the response never contains the password), `POST …/cameras/{camera_uid}/live-session/`, `DELETE …/live-session/{session_id}/`.

## 10. Simulator

The backend device simulator (`shipments/services/device_simulator.py` and its management command) implements every message in this document: telemetry on an interval, alerts, the scan and door HTTPS calls, command verification and acks (including signature and expiry rejection), Wi-Fi scan and set with both success and rollback paths (`--wifi-outcome ok|fail|silent`), and `stream.start`/`stop` publishing a test pattern (ffmpeg `testsrc`) to a local MediaMTX when one is running, or acking without media when not.

Clarifications (backend, 2026-10-28): the device side lives in `hardware_devices/control_plane/simulated_device.py`, reached through
`DeviceSimulator(device).control_plane(...)` and `manage.py qbox_simulate_device v2-announce|v2-telemetry|v2-alert|v2-commands`. In tests it
publishes straight into the consumer's handler (no broker). It fetches the keyset as the device would, keeps the idempotency store, opens a
sealed Wi-Fi secret only when given the certificate's private key (otherwise it acks `rejected` `DECRYPT_FAILED`), and publishes a stream only
when `ffmpeg` and `QBOX_MEDIAMTX_PUBLISH_URL` (rtsp://) exist.

## 11. What firmware must implement (checklist for the hardware team)

1. Announce `control_plane_versions: [1, 2]`; v2 envelope with `boot_id`, `seq`, `clock_synced`.
2. `telemetry.report` on interval, boot and request, with every field in §5.1 that the hardware can measure (`null` otherwise).
3. `device.alert` for the §5.3 alerts the hardware can detect.
4. Retained `configuration.set` handling with `config_version`.
5. Command verification (Ed25519, `kid` keyset fetched over mTLS and cached, expiry, own `device_uid`), idempotency store, acks.
6. `device.reboot`, `device.firmware_info`, `telemetry.request`, `door.remote_open` (one lock, one pulse per `command_id`, then the A1 door events).
7. Wi-Fi: scan, sealed-secret decrypt with the certificate private key, connect with automatic rollback, acks over the network that works.
8. Streams: on-demand publish to MediaMTX with the one-time credential, stop on command or at `max_duration_s` + 30 s, internal and external cameras.
9. Never log the Wi-Fi passphrase, publish credentials or full QR codes.

## 11b. Revisions

- r2 (2026-10-28, before any firmware): Q5 resolved, `stream.start` carries `publish_url`; Q6 resolved, `door.remote_open` carries `authorization_reference`. Both additive.

## 12. Open questions (hardware team)

- Q1: certificate key type (P-256 assumed, §7.3).
- Q2: which sensors exist: door sensor, lock feedback, occupancy, enclosure tamper, battery/UPS, enclosure temperature.
- Q3: internal camera: present on the current locker? Resolution/fps budget for two simultaneous streams on the Pi.
- Q4: is SRT available in the camera pipeline, or RTSP only?

Clarifications (backend, 2026-10-28; answers welcome):

- Backend-to-device messages (`command.request`, `configuration.set`) carry `boot_id: "backend"` and `seq: 0`; the device de-duplicates them by
  `command_id` / `config_version`, never by `seq`.
- Live view: viewers of the same camera share one stream; the publish path carries the first viewer's `session_id`. A viewer whose token is not
  renewed within 120 s has left, so `stream.stop` can come before `stream_idle_timeout_s`. Renewal is `PATCH …/live-session/{session_id}/`.
- Q5: how the device learns the central MediaMTX ingest host (`stream.start` has only `publish_path` and `publish_credential`).
- Q6: `door.remote_open` has no `authorization_reference`, so its door events cannot use the A1 door-events endpoint yet.
- The backend refuses `wifi.set_credentials` (409 `DEVICE_KEY_UNAVAILABLE`) for a certificate that is not P-256 or X25519 (Q1).
