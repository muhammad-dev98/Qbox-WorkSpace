# Firmware to-do: merchant lockers and the MQTT control plane v2

For the hardware team (qbox-hardware). Written 2026-10-28 by E1 from `contracts/mqtt/device-control-plane-v2.md` §11 and
`contracts/api/locker-device-v2-addendum-merchant-lockers.md` §9. The backend side and a device simulator are built on branch
`oto/e-devices` (Qbox-Backend: `hardware_devices/control_plane/`, `hardware_devices/merchant/`); firmware is not started.
Nothing here is new contract: where the backend had to pick a detail the contract left open, it is marked **Backend assumes**.

## A. Merchant-locker QR flow (addendum A1, HTTPS mTLS, online only)

1. QR reader in the camera agent: byte-mode QR **version 4** (54-character `QL1.` codes) and v1 opaque codes, from a phone screen.
2. Local format check only: `QL1.` + exactly 50 base64url characters, else "Code not recognised", no request. Never try to verify a `QL1` code.
3. Debounce the same text for 3 s; a new UUID `device_event_id` per physical scan.
4. `POST /api/v1/shipments/portal/device/scan/` `{token, device_event_id}`; 5 s connect / 5 s read; on timeout retry **once with the same id**.
5. On 200, unlock only `component_key` (`"door"` on today's one-door locker), one pulse per `command_id`, ack the matching `LOCK_UNLOCK` once.
6. Door sensor events to `POST /api/v1/shipments/portal/device/door-events/`: `OPEN_CONFIRMED`, `CLOSED_CONFIRMED` (this one moves the parcel),
   `OPEN_FAILED`, `DOOR_LEFT_OPEN` after 120 s (or the configured `door_left_open_s`); resend each unchanged until 200.
7. Error handling per A1 §6 (403 reasons, 409 `DOOR_BUSY`, 429 `PORTAL_LOCKED`, 5xx/timeout = "Locker offline", never open). A 4xx is final.
8. Screen/LED/buzzer texts of A1 §6 in Arabic and English.
9. Logs hold `token_digest` (first 16 hex of SHA-256(code)) only, never a code.

## B. Control plane v2 (MQTT)

1. Announce `"control_plane_versions": [1, 2]` in the v1 heartbeat `payload.capabilities`. Until then the backend shows "update firmware"
   and sends no v2 command.
2. v2 envelope on every device message: `message_id`, `device_uid` (= certificate CN), `message_type`, `timestamp`, `clock_synced`,
   `schema_version: 2`, `boot_id` (new UUID per boot, at most 64 chars), `seq` (+1 per message within a boot, from 1), `payload`. Max 64 KiB.
   The backend drops a repeated `(boot_id, seq)` and any message whose `device_uid` is not the topic's or the certificate CN.
3. Topics `qbox/v2/devices/{device_uid}/`: publish `telemetry`, `events/connectivity`, `events/camera`, `events/device`, `wifi/scan-result`,
   `command-ack`; subscribe `commands` and `configuration` (retained). QoS 1.
4. `telemetry.report` every `telemetry_interval_s` (default 60, 15 to 900), on boot and on `telemetry.request`, with every §5.1 field the
   hardware can measure, `null` otherwise. The backend marks the locker offline after 3 missed intervals.
5. `device.alert` for what the hardware can detect: `DOOR_LEFT_OPEN`, `DOOR_FORCED`, `TAMPER`, `POWER_LOST`, `POWER_RESTORED`, `OVERHEAT`,
   `CAMERA_DOWN`, `STORAGE_LOW`, with `severity` (`error`/`critical` notify the merchant; `DOOR_FORCED` and `TAMPER` open a security incident).
6. Retained `configuration.set`: apply only a higher `config_version`; ack `command.ack` with `command_id` = `"config-<version>"`, `succeeded`.
7. Command verification before anything runs:
   - fetch the command keyset over mTLS `GET /api/v1/devices/keys/?use=command` (ETag / `If-None-Match`, cache it; refetch on an unknown `kid`);
   - Ed25519 over `"qbox-cmd-v2\n" + device_uid + "\n" + command_id + "\n" + command + "\n" + issued_at + "\n" + expires_at + "\n" +
     canonical_json(parameters)` (keys sorted, no spaces, UTF-8, non-ASCII not escaped);
   - reject (`rejected`, `BAD_SIGNATURE`) a bad signature, unknown `kid`, or a `device_uid` that is not yours; reject `EXPIRED` when
     `expires_at` is past and the clock is synced;
   - idempotency store: last 500 `command_id`s per boot + last 50 across reboots; a repeat is acked again with the stored result.
   - **Backend assumes**: backend-to-device messages carry `boot_id: "backend"` and `seq: 0`; dedupe them by `command_id` /
     `config_version`, never by `seq`.
8. Acks `accepted` / `in_progress` / `succeeded` / `failed` / `rejected` (never `timed_out`); the backend times a command out at
   `expires_at` + 30 s (lifetimes 120 s, 300 s for `wifi.set_credentials`).
9. Commands: `telemetry.request`, `device.firmware_info`, `device.reboot` (`in_progress` before, `succeeded` after boot with the same
   `command_id`), `door.remote_open` (one lock, one pulse per `command_id`), `wifi.scan` (then `wifi.scan_result`: at most 30, strongest first,
   no hidden SSIDs), `wifi.set_credentials`, `stream.start`, `stream.stop`.
10. Wi-Fi set: open `sealed_secret` with the **mTLS certificate private key**: ECDH (P-256, or X25519 per `alg`) with `epk`, HKDF-SHA256 with no
    salt and info `"qbox-wifi-v2" + device_uid + command_id` to 32 bytes, AES-256-GCM with the 12-byte `iv` and AAD = `command_id`; plaintext is
    the passphrase (empty for an open network). Failure: `rejected` `DECRYPT_FAILED`. Keep the previous profile until DHCP + DNS + MQTT work on
    the new one; `accepted` -> `in_progress` (`result.phase: connecting`) -> `succeeded` (`{ssid, signal_percent, ipv4}`, over the new network)
    or `failed` (`error.code` = connectivity v1 reason, `result.rolled_back: true`, over the previous network). Roll back by itself after
    `rollback_after_s` (90).
11. Streams: on `stream.start` publish RTSP (or SRT) to the central MediaMTX at `publish_path` with `publish_credential` as the password
    (the backend's MediaMTX auth hook checks it); stop on `stream.stop` or at `max_duration_s` + 30 s by itself. Internal and external cameras.
12. Never log the Wi-Fi passphrase, a sealed secret, a publish credential or a full QR code.

## C. Open hardware questions (please answer in the contract §12 / A1 §10)

- Q1: certificate key type. The backend seals Wi-Fi secrets to **P-256** (or X25519) keys only; it refuses RSA certificates with
  `DEVICE_KEY_UNAVAILABLE` (onboarding accepts RSA ≥ 2048 today). Are all locker certificates P-256?
- Q2: which sensors exist: door sensor, lock feedback, occupancy, enclosure tamper switch, battery/UPS, enclosure temperature?
- Q3: is the internal camera on the current locker? Resolution / fps budget for two simultaneous streams on the Pi?
- Q4: SRT in the camera pipeline, or RTSP only?
- Q5 (new): where does the device learn the central MediaMTX ingest host? `stream.start` carries only `publish_path` and the credential.
  **Backend assumes** a provisioning/configuration value; proposal: add `publish_url` to `stream.start` parameters (contract change).
- Q6 (new): door events after `door.remote_open` need an `authorization_reference` (A1 door-events endpoint). Proposal: the backend adds
  `authorization_reference` to the `door.remote_open` parameters (contract change), or remote-open door events go over MQTT only.
- A1-Q1: QR version 4 read distance and success rate from phone screens (glare, brightness).
- A1-Q2: door sensor and lock feedback present? (Without them the proof level drops to `DEGRADED`.)
- A1-Q3: the real inner size of the one door (the backend refuses parcels larger than 450 x 450 x 550 mm, a design value).
- A1-Q4: is offline opening needed for merchant lockers?
