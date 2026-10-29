# Deploying `feature/oto-parity` for testing (dev/staging)

Status 2026-10-28: **nothing is deployed.** The VPS has no separate dev environment (see §1); deploying the branch there would be a
production deploy, which needs the owner's decision (§3).

## 1. What runs on the VPS today (inspected read-only, 2026-10-28)

| Item | Fact |
|---|---|
| Host | `root@69.62.125.223` (Hostinger `srv1117845`), 2 vCPU, 8 GB RAM (~5 GB available), disk 96 GB (31 GB free). History: a 20 % CPU cap after heavy test runs on 2026-10-05; never run test suites here. |
| Backend | `/var/www/Qbox-Back-End`, branch `main` (`3b4f92c5`), Docker Compose project `qbox-development` from `docker-compose.development.yml` |
| Containers | web (127.0.0.1:18080), websocket (:18081), worker, beat, mqtt-consumer (:19101), mqtt-publisher (:19102), db `postgres:16-alpine` (:15432, DB `qbox_development`, 268 MB), redis (:16379), rabbitmq, emqx (8883 public, 1884 local), minio (:19000/19001), mediamtx (8554 RTSP, 8189/udp WebRTC, :8889 local) |
| Env files | `.env.development` (live config incl. Salla + Aramex UAT names), backups `.env.development.bak-2026-10-19`, `.bak-2026-10-28`; `.env.prod`, `.env.example` |
| Host services | nginx, docker, coturn, pm2-root, `qbox-media-relay-bridge`, `qbox-relay-agent`, tailscaled |
| nginx sites | `backend.qbox.sa` **and `dev.qbox.sa` in the same server block** → web/websocket/emqx dashboard; `merchant.qbox.sa`, `super-admin.qbox.sa`, `factory.qbox.sa` → static panels from `/var/www/qbox-panels/<panel>/current` (releases dir + `current` link) |
| Deploys | every push to backend `main` runs `deploy.sh` through GitHub Actions: pull → build (old images keep serving, tagged `:rollback`) → **backup only when migrations are pending** (`/root/qbox-ops/backup-daily.sh`, dumps under `/root/backups`, 1.2 GB) → migrate → collectstatic → restart → health gate → rollback on failure |
| Data | real merchants and customers. Containers are named "development" but they serve production traffic. |
| Outbound | Aramex UAT `ws.uat.aramex.net:443` times out at TCP from this IP (allowlist requested from Aramex; re-checked 2026-10-28: still timing out) |

## 2. Why the branch is not deployed

- `dev.qbox.sa` is an alias of the production backend, so "the dev VPS" and production are the same stack, database and MQTT broker.
- `feature/oto-parity` carries new migrations (shipping, lockers, boxes, pricing, …) and new Celery beat jobs. Running them on this DB is a
  production release; the brief and `docs/PLAN.md` put production deploys on the stop-and-ask list.
- The panel build would replace `merchant.qbox.sa` for every merchant.

## 3. Options for the owner

**(a) Isolated staging stack on the same VPS (recommended if the RAM headroom holds):**

1. Back up first: `/root/qbox-ops/backup-daily.sh` (or `docker exec qbox-development-db pg_dump -Fc …`) and copy the dump off the server.
2. Clone the repo into `/var/www/Qbox-Staging` at `feature/oto-parity`; compose project `qbox-staging` with its own `docker-compose.staging.yml`
   (ports 28080/28081, db 25432, redis 26379; no second EMQX/MediaMTX at first: reuse them with separate credentials and a `qbox-staging/`
   topic ACL, or leave device features to the simulator), its own `.env.staging` (new `SECRET_KEY`, own DB, Salla **demo** app credentials,
   Aramex UAT, every money / auto-ship / push-back flag OFF).
3. Seed: empty DB + migrations + a demo merchant. Never copy production data into staging.
4. nginx: new `staging.qbox.sa` (backend) and `staging-merchant.qbox.sa` (panel build from `feature/oto-parity` with `QBOX_BACKEND_ORIGIN=https://staging.qbox.sa`), Let's Encrypt certificates.
5. Salla demo app: callback and webhook URLs → `https://staging.qbox.sa/...` (see the Salla checklist from agent C).
6. Limits: `mem_limit` on every staging container (total ≤ 1.5 GB), worker concurrency 1, no test suites on the VPS.
7. Rollback: `docker compose -p qbox-staging down` and remove the nginx sites. Production is untouched.

**(b) A separate small staging VPS:** the same steps, no shared resources; best isolation.

**(c) No staging:** run the E2E locally against the simulator and Salla's webhook simulator, and test against the real demo store only after the
owner releases the branch to `main` through the normal pipeline.

## 4. When a staging deploy is approved (checklist)

1. Full backend and panel gates green on GitHub Actions for the exact commit.
2. Backup of the production DB taken and size recorded (even though staging has its own DB) before any change on the server.
3. Deploy staging, `manage.py migrate` on the staging DB only, health checks `/health/live` and `/health/ready`.
4. Smoke checks: login on the staging panel, list shipments, simulator drop-off → pickup, Salla demo webhook → draft.
5. Record the commit, time and results in this file.

## 5. Brand portal (track.qbox.sa): what the owner sets up

The branded tracking, COD-confirmation and returns pages are served by the backend at `/api/v1/portal/<slug>/<key>/...`. Customers reach them as `https://track.qbox.sa/<slug>/<key>/...` (`BRAND_PORTAL_BASE_URL`, default `https://track.qbox.sa`). Nothing links to them until the flag `brands.portal_links_enabled` is turned ON (default OFF: tracking links pushed to Salla/Zid and put in notices stay as they were).

1. **DNS**: an `A` (and `AAAA` if used) record `track.qbox.sa` pointing at the same host as `backend.qbox.sa`.
2. **TLS**: a certificate that covers `track.qbox.sa` (add it to the existing certificate, or a new one with certbot `-d track.qbox.sa`); redirect HTTP to HTTPS.
3. **Reverse proxy**: a server block for `track.qbox.sa` that sends only `/<slug>/<key>/...` paths to the backend's `/api/v1/portal/...` and nothing else (the backend's own upstream name and certificate lines are as in `nginx-qbox-full.conf`):
   ```nginx
   server {
       listen 443 ssl http2;
       server_name track.qbox.sa;
       # ssl_certificate / ssl_certificate_key / options as for backend.qbox.sa, with the track.qbox.sa certificate

       location ~ ^/[a-z0-9-]+/[A-Za-z0-9_-]+/ {
           rewrite ^/(.*)$ /api/v1/portal/$1 break;  # /<slug>/<key>/track/<ref>/ -> /api/v1/portal/<slug>/<key>/track/<ref>/
           proxy_pass http://127.0.0.1:8000;          # the same backend upstream as backend.qbox.sa
           proxy_set_header Host backend.qbox.sa;
           proxy_set_header X-Real-IP $remote_addr;
           proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
           proxy_set_header X-Forwarded-Proto https;
       }
       location / { return 404; }
   }
   ```
   Keep rate limiting working: the backend throttles these pages with `QBOX_THROTTLE_PUBLIC_TRACKING` (default 60/min per client), so the proxy must forward the real client address (`X-Forwarded-For`). Check the upstream address against the existing `backend.qbox.sa` block before using the one above.
4. **Settings**: `BRAND_PORTAL_BASE_URL` (only if the host differs), the platform setting `brands.portal_links_enabled` (when the pages are tested), and for returns `shipping.return_links_enabled`.
5. **Test before turning the flag on**: open `https://track.qbox.sa/<slug>/<key>/` from a brand's detail page in Brands (the "Tracking and returns link"), search a shipment of that brand, check Arabic (RTL) and English, check that a wrong key shows the same 404 page for every kind of wrong link.
6. **Messages**: COD confirmation and status notices go through `QBOX_CUSTOMER_MESSAGE_PROVIDER` (`log` by default: nothing is sent). A real WhatsApp/SMS provider is added as a class in `shipping/services/customer_messages.py` (`PROVIDERS`) once the owner chooses one.

## 6. Maps (merchant panel)

The Warehouses page draws a Google map and "Fill from Map" lets the merchant click the exact spot when `NEXT_PUBLIC_GOOGLE_MAPS_API_KEY` is set at build time (`NEXT_PUBLIC_MAPS_PROVIDER=google` is the default). With no key the panel keeps its schematic map and makes no third-party call.

1. Create a Google Maps JavaScript API key, restricted to the panel's domain (HTTP referrers) and to the Maps JavaScript API only.
2. Set `NEXT_PUBLIC_GOOGLE_MAPS_API_KEY` for the panel build (it is public by design: the referrer restriction is the protection).
3. **The panel's Content-Security-Policy must allow Google Maps** (`deploy/nginx/qbox-panel-headers.conf` is not changed by this branch; it is a security header, so the owner applies it): `script-src` add `https://maps.googleapis.com`; `connect-src` add `https://maps.googleapis.com`; `img-src` add `https://maps.gstatic.com https://maps.googleapis.com`; `style-src` add `https://fonts.googleapis.com`; `font-src` add `https://fonts.gstatic.com`. Without it the map fails to load and the panel falls back to the schematic map by itself.
4. Mapbox: not built. Another provider is one more component next to `GoogleMapSurface` and one more branch in `activeProvider()`.

## 7. WhatsApp / SMS

COD confirmation, locker pickup codes and shipment status notices all send through one interface: `shipping/services/customer_messages.py` (`Provider.send(channel, phone, text) -> "sent" | "not_sent"`, chosen by `QBOX_CUSTOMER_MESSAGE_PROVIDER`, default `log`: it records that a message was due and sends nothing, never the text). When the owner chooses Unifonic, Taqnyat, Twilio or another provider, add a class with that `send` and register it in `PROVIDERS`; no other code changes. Credentials belong in the VPS environment, not in the repository.
