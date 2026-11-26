# Camera relay (central streaming)

Written 2026-11-23. Feature flag: `CAMERA_RELAY_ENABLED` (backend env, **default off**). Turned on for the dev=production stack the same day.

## What it does

A viewer used to reach into the board: panel -> backend WHEP proxy -> SSH reverse tunnel -> the board's own MediaMTX, with a TURN relay set up on the
board per viewer. Measured: 2-3 s for the board's answer on every connect, and every viewer depended on the board's Wi-Fi.

Now, while somebody watches a camera, **the board pushes one copy to the central MediaMTX** (the `qbox-development-mediamtx` container on the VPS) and
viewers read it there (WebRTC, public ICE address). Measured with the board already pushing: the viewer's WHEP answer takes about 0.35 s instead of about 3 s.

```
panel --POST relay-session--> backend --STREAM_START (MQTT, v1 command, sealed credential)--> board
board streaming agent: ffmpeg -c copy  rtsp://127.0.0.1:8554/<path>  ->  rtsp://relay:<credential>@<vps>:8554/<path>      (TCP, no transcoding)
panel --WHEP POST /media/relay-whep/<camera>/ --> backend proxy --> central MediaMTX (docker network)  --> viewer (WebRTC, UDP/TCP 8189)
```

The panel falls back to the direct route by itself when the relay is off, the board firmware is too old (`Unsupported command`), or the relay does not
deliver video in 14 s (that board is then served directly for 5 minutes). `?route=direct` forces the old route, `?ice=relay` simulates a remote viewer.

## Lifecycle and safety

* Backend `cameras/relay_stream.py`: a viewer session lasts 120 s and the page renews it every 60 s. The first viewer sends `STREAM_START`; later viewers join.
  `cameras.relay_sweep` (celery beat, every 30 s) re-sends `STREAM_START` while viewers remain and sends `STREAM_STOP` when none do.
* The board pushes on a **lease** (`CAMERA_RELAY_LEASE_SECONDS`, default 300 s, refreshed every 120 s). If the backend disappears the board stops pushing by itself.
* The publish credential is never stored: HMAC(SECRET_KEY, camera + stream epoch), recomputed to check; it travels sealed in the command row and is dropped after publish.
* The central MediaMTX asks the backend (`/api/v1/media/mediamtx-auth/`, over the docker network) for every publish and read. Before 2026-11-23 it had the default
  allow-all auth with 8554 open to the internet (scanners were connecting). Publish needs the credential; read needs a live viewer token, or loopback RTSP
  (only a process on the board itself can do that: the tunnel carries WebRTC HTTP only).
* Board side (`Qbox-Hardware/platform/qbox_platform/camera/relay.py`): the command handler writes `/var/lib/qbox/relay-streams/<camera>.json` (0600); the streaming
  agent's relay thread reconciles every 0.5 s and restarts a dead push with a 0.5 -> 3 s back-off. It never touches the always-on local streams.

## Operating it

| Want | Do |
|---|---|
| Turn it off | set `CAMERA_RELAY_ENABLED=false` in `.env.development`, `docker compose up -d --force-recreate web worker beat`. Panels use the direct route at once. |
| See why a push exits | `journalctl -u qbox-streaming-agent | grep relay_push_exited` on the board (reason is logged, credentials redacted). |
| Is the board pushing? | central MediaMTX log: `is publishing to path 'qbox/<device>/cameras/<camera>'`. |
| Commands | `DeviceCommand` rows of type `STREAM_START` / `STREAM_STOP`. |

Settings: `CAMERA_RELAY_PUBLISH_URL` (what the board pushes to), `CAMERA_RELAY_WHEP_BASE` (what the backend proxies to), `INTERNAL_SERVICE_HOSTS` (Host names accepted for container-to-backend calls).

## Cloudflare (decision 2026-11-23)

Cloudflare Realtime SFU would also work (publish with WHIP, read with WHEP; ingress free, egress $0.05/GB after 1000 GB a month) and would take video load off the VPS.
Not used now: it needs a Cloudflare Realtime app (account and keys) that does not exist yet. Cloudflare **TURN** on the board was measured twice and was slower and
erratic than the VPS coturn (9.7 s for one camera), so it stays off for boards (`QBOX_TURN_PROVIDER=coturn`). The relay is provider-agnostic on the board
(`publish_url`), so moving the ingest to Cloudflare later is a backend change, not a firmware one. Revisit when the number of watched cameras makes VPS bandwidth matter.

## Latency findings (2026-11-23)

Measured with the per-stream overlay (RTT, jitter-buffer, freezes) on the Smart Locker PCB, 1280x720@25, two cameras:

| Route | RTT | Browser buffer | Freezes |
|---|---|---|---|
| Direct from the board, viewer on the same LAN | 3-22 ms | 10-60 ms | 0-1 per minute |
| Central relay over RTSP/TCP (viewer 145 ms from the VPS) | 145 ms | 30-80 ms | 7-8 per 40 s |
| Central relay over SRT, 250 ms latency | 135-200 ms | 35-45 ms | 20+ per minute |
| Central relay over SRT, 600 ms latency | 145-355 ms | 40-46 ms | 10 per 35 s |

* The browser is not the bottleneck (small jitter buffer). The relay's freezes come from the **board's uplink**: ping from the board loses 4-15% of packets even
  to its own router, and ~150 ms to the VPS. TCP stalls on each loss; SRT's bounded retransmit window (<= ~4 x RTT) cannot recover them either. The fix is the link
  (wired Ethernet or a better access point, 5 GHz), not the protocol.
* A viewer on the same public address as the board is therefore sent straight to the board (`CAMERA_RELAY_PREFER_LOCAL`, the board reports its address to
  `/devices/relay/presence/` every 4 minutes). If that direct route does not connect, the page switches to the relay and remembers it.
* Wi-Fi power saving is off on the board (`wifi.powersave=2`; in the image: `/etc/NetworkManager/conf.d/20-qbox-wifi-no-powersave.conf`).
* SRT stays available: set `CAMERA_RELAY_PUBLISH_URL=srt://<vps>:8890` and `CAMERA_RELAY_SRT_LATENCY_MS`. Not the default because it measured worse on this link.
* `?route=direct` / `?route=relay` on the page force a route; `?jb=<ms>` sets the browser jitter-buffer target.

## Freeze fix (2026-11-23, later)

Cause found with the per-stream overlay and a minute of 100 ms pings: the LAN itself loses ~4% of packets in short random bursts (2.4 GHz interference; median 3.8 ms, p99 109 ms, max 323 ms).
On the direct route a lost packet is re-requested over a 4 ms path and nobody notices. On the relay route the viewer is ~145 ms from the server, so each loss takes ~145 ms to
recover, longer than Chrome's ~22 ms jitter buffer, and shows as a freeze (7-12 per 40 s per camera).

* Fix: the page sizes Chrome's jitter buffer from the measured round trip (`jitterTargetMs`: nothing near the source; 250 ms floor via the server, 1.8 x RTT + 30 ms, max 400).
  Measured via the relay: 0-3 freezes per 28 s (was 7-12 per 40 s) for about +250 ms of delay. Direct route: unchanged, 0 freezes, 21 ms buffer.
* Tried and rejected: SRT (more freezes), 1 Mbps (same freezes: the buffer is what matters, not the bitrate). BBR is on (`/etc/sysctl.d/90-qbox-network.conf` in the image): neutral
  in this test, kept because cubic is the wrong default for a lossy uplink.
* Not a cause: the radio's "firmware rejected country setting" messages (cmdline `cfg80211.ieee80211_regdom=SA`) cause ~4 re-associations an hour, not per-second stalls.
* The real remaining limit is the radio environment at the board and the viewer (Ethernet or 5 GHz fixes it); a VPS nearer than ~145 ms would also cut the relay penalty.
