# Locker device contract v2, addendum A1: merchant lockers (QR drop-off and pickup)

| | |
|---|---|
| Status | DRAFT, 2026-10-28. Backend implemented on `feature/oto-parity` (Qbox-Backend). Firmware: not started. |
| Extends | `locker-device-v1.md` (endpoints, mTLS, door events) and `locker-device-v2.md` §3.1 (purpose codes). |
| Owner of the backend side | Qbox-Backend (`shipping/services/locker_codes.py`, `locker_scans.py`, `merchant_lockers.py`) |
| Owner of the device side | qbox-hardware (camera/QR agent, lock control, door sensors, screen/LED) |
| Compatibility | Additive. v1 opaque codes and every existing endpoint are unchanged. |

## 1. What this adds

A merchant owns a QBox locker. A customer who chose "QBox locker" at the store's checkout collects their order from it with a QR code.

**The QBox locker today has ONE door** (layout `QBOX`: one compartment, `index` 0, `component_key` `"door"`). Whoever opens a door sees
everything behind it, so the backend puts **one order at a time** behind a door: a merchant cannot send a second order to the locker until
the first is collected or taken back. Everything below also works for a future multi-compartment model (one order per compartment), which is
why the code still carries a compartment index. Three code purposes are added:

| Purpose | Who holds the code | What it opens (one-door locker: the door) | Made when |
|---|---|---|---|
| `DROPOFF` | Whoever loads the parcel (merchant staff or a courier) | The compartment the backend reserved for that parcel | The merchant sends the order to the locker |
| `PICKUP` | The merchant's customer | The compartment holding their parcel | Only after the door closed on the loaded parcel |
| `RETRIEVE` | The merchant | The compartment of a parcel the customer did not collect | After the pickup window (default 72 h), or when the merchant takes it back |

The device sees only codes. It never needs to know the purpose to act: the backend answers with the one compartment to open.

## 2. Purpose codes (extends v2 §3.1)

| Code | Name |
|---|---|
| 5 | `DROPOFF` (merchant locker) |
| 6 | `PICKUP` (merchant locker) |
| 7 | `RETRIEVE` (merchant locker) |

Codes 8..255 stay reserved.

## 3. Code format `QL1`

```text
code    = "QL1." || base64url_nopad(payload || mac)        ; always 54 ASCII characters
payload = v (1) | purpose (1) | device_tag (6) | compartment (1) | ref (8) | exp (4)   ; 21 bytes, integers big-endian
mac     = HMAC-SHA256(server key, "qbox-locker-code-v1" || payload)[0..16]             ; 16 bytes
```

- `v` = `0x01`. `device_tag` = first 6 bytes of SHA-256(`"qbox-device:" + device UUID`). `compartment` = compartment `index` (always `0` on the one-door locker).
  `ref` = 64 random bits. `exp` = Unix seconds.
- The key is a server secret. **Devices cannot verify a `QL1` code and must not try**: only the format check in §5 step 1 is local.
- The code never contains an order number, AWB, phone number or database id.
- QR: the 54-character code only (no URL), byte mode, error correction **M**, which fits **QR version 4** (33×33). The customer's pickup
  page (`/pickup/<code>/`) and printed drop-off slips show exactly this. Whether the camera reads version 4 from a phone screen at the
  intended distance and light is **UNKNOWN: VERIFY** with the hardware team (same open question as v2 §3.3 for version 8).

## 4. Online only (decision for this version)

Merchant-locker codes are verified **online only**. With no answer from the backend the locker does not open.

- Why: a merchant locker is at a shop with mains power and a network. Offline opening needs the Ed25519 keyset, a trusted clock and a
  durable used-code store (v2 §3.5 to §3.7), and none of these is built or verified on the device yet (v2 open questions Q3 and Q4).
  A wrongly opened compartment hands a customer's parcel to a stranger; a closed one only delays them.
- The device shows a clear message (§7) and the customer can try again. Later, `QL1` can be replaced by v2 `Q2` signed tokens with
  `policy.offline_purposes` including 5..7. That would be a new addendum version.

## 5. Scan flow (device MUST)

1. The camera reads a QR. If the text starts with `QL1.` it must be exactly 54 characters from the base64url alphabet; otherwise show
   "Code not recognised" and stop (no request). Other strings (v1 opaque codes) follow v1 unchanged.
2. Debounce: ignore the same text for 3 seconds after a scan, so one QR held in front of the camera is one request.
3. `POST /api/v1/shipments/portal/device/scan/` over mTLS (v1 §2), body `{"token": "<code>", "device_event_id": "<new UUID per physical scan>"}`.
   Timeouts: 5 s connect, 5 s read. On a timeout, retry **once with the same `device_event_id`** (the backend replays the same answer and
   creates no second unlock).
4. On `200`, the response is:

   ```json
   {
     "success": true,
     "data": {
       "authorization_reference": "8a1f6c2e-…",
       "command": "LOCK_UNLOCK",
       "command_id": "c5e1b8f2-…",
       "component_key": "door",
       "compartment": {"index": 0, "label": "1"},
       "purpose": "DELIVERY"
     },
     "meta": {"token_format": "QL1"}
   }
   ```

   Unlock **only** the lock named by `component_key` (on the one-door locker always `"door"`; on a multi-compartment model the lock of
   `compartment.index`). Never open another one, and never open more than one per scan. `purpose` is `DELIVERY` for a drop-off and `COLLECTION` for a pickup or retrieve (v1 session purposes).
   The same `command_id` also arrives as the normal `LOCK_UNLOCK` command; acknowledge it once, as for any command (v1 §5), and never
   pulse the lock twice for one `command_id`.
5. Report the door through `POST /api/v1/shipments/portal/device/door-events/` with the `authorization_reference` (v1 §4):
   - `OPEN_CONFIRMED` when the door sensor reads open;
   - `CLOSED_CONFIRMED` when it reads closed and locked again. **This event moves the parcel** (loaded: "in the locker" and the customer
     gets their code; collected: "delivered" to the store);
   - `OPEN_FAILED` if the lock did not open (the backend revokes the authorization; a new code is needed);
   - `DOOR_LEFT_OPEN` if the door stays open longer than 120 s (the backend also detects this itself and alerts the merchant).
   Each event has its own `device_event_id`; resend it unchanged until the backend answers `200` (it de-duplicates).

## 6. Errors (device MUST handle)

| HTTP | `errors.code` | `errors.fields.reason` | Device does |
|---|---|---|---|
| 403 | `ACCESS_TOKEN_INVALID` | `MALFORMED`, `BAD_SIGNATURE`, `INVALID`, `UNKNOWN` | "Code not valid" |
| 403 | `ACCESS_TOKEN_INVALID` | `WRONG_QBOX` | "This code is for another locker" |
| 403 | `ACCESS_TOKEN_INVALID` | `WRONG_COMPARTMENT` (multi-compartment models only), `WRONG_PURPOSE` | "Code not valid" |
| 403 | `ACCESS_TOKEN_INVALID` | `EXPIRED` | "This code has expired. Ask the store for a new one." |
| 403 | `ACCESS_TOKEN_INVALID` | `USED`, `REVOKED` | "This code was already used or replaced" |
| 409 | `DOOR_BUSY` | | "Another door is open. Close it and scan again." |
| 429 | `PORTAL_LOCKED` | | "Locker paused after too many wrong codes. Try again later." |
| any 5xx, timeout, no network | | | "Locker offline. Try again in a minute." Never open. |

A `4xx` is final for that scan: do not retry it. Devices must not log full codes. Log `token_digest` = the first 16 hex characters of
SHA-256(code).

## 7. Screen, LED and buzzer

These are hardware-owned. The texts in §6 are the recommended wording, in Arabic and English. On a successful unlock, show the
door ("Door open: take your order" / "Door open: put the parcel in"). On a multi-compartment model show the compartment `label` and light
its LED if it has one.

## 8. Abuse protection (backend, for reference)

- Every scan is recorded (accepted, refused, locked out, with the reason). The record never holds the code.
- After `QBOX_LOCKER_SCAN_FAIL_LIMIT` (10) refused scans in 15 minutes the locker refuses every code for 15 minutes (`429 PORTAL_LOCKED`).
  A TAMPER security incident is opened and the merchant is notified.
- A code that was already used, shown again, opens a security incident. A code refused at the wrong locker is not burned.

## 9. What firmware must implement (checklist)

1. A QR reader in the camera agent that decodes byte-mode QR version 4 (and v1 codes) from a phone screen, and passes the text to the
   locker agent.
2. The `QL1.` format check, the 3-second debounce, and a new UUID `device_event_id` per physical scan (§5 steps 1 to 3).
3. The scan call over the existing mTLS client, with a single same-id retry on timeout.
4. Lock control of the door (`component_key` `"door"`), with at most one unlock pulse per `command_id`, and the command acknowledgement.
   A future multi-compartment model unlocks by `compartment.index` / `component_key`.
5. A door sensor (open/closed, and locked again where the lock reports it), and `OPEN_CONFIRMED`, `CLOSED_CONFIRMED`, `OPEN_FAILED` and
   `DOOR_LEFT_OPEN` (120 s) door events with retries until acknowledged.
6. Online-only behaviour: no local verification of `QL1`, no opening without a `200`.
7. The screen/LED/buzzer feedback for every row of §6, in Arabic and English.
8. No full code in any log; `token_digest` only.
9. Nothing compartment-specific today: the backend's layout for the QBox locker (`hardware_devices/compartment_layouts.py`, type `QBOX`)
   is one door, key `"door"`, inner size 450 × 450 × 550 mm (design value: **UNKNOWN: VERIFY** the real inner size, because the backend
   uses it to refuse parcels that do not fit).

## 10. Open questions

- A1-Q1: the camera's read distance and success rate for QR version 4 on phone screens (glare, brightness).
- A1-Q2: does the door have a sensor and lock feedback? If not, the backend's proof level drops to `DEGRADED` (v1).
- A1-Q3: the real inner size of the door's space (for the fit check), and the component keys if a multi-compartment model is built.
- A1-Q4: offline opening for merchant lockers: needed? If so, move these purposes to v2 `Q2` tokens (§4).

## 11. Simulator

`shipments/services/device_simulator.py` (backend) drives the same service the scan endpoint calls (`scan`, `door`, `full_cycle`).
`shipping/tests/test_merchant_lockers_m6.py` runs a Salla order through drop-off and pickup on it and checks every refusal in §6.
