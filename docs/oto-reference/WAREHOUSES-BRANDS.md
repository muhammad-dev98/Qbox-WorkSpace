# Warehouses and Brands (OTO parity), 2026-10-29

What was inspected on app.tryoto.com (read only: nothing saved, created, uploaded or deleted) and what the docs say.

## OTO, as seen
- **Warehouses** `/warehouses`: columns name, code, operational hours pill, mobile, city, address, serving radius min/max filter, preparation, status; inline filters; Map View (Google map, warehouse pins, "Scan Area"); Upload Multiple Warehouses (template download, XLS/XLSX, 100 MB, description); Add Warehouse = 3 steps: Location (name, code, country, short address code with a lookup icon, full address line + Fill from Map, building, street, secondary number, city picker with "most used", district, ZIP), Contact info (sender name, sender email, mobile, VAT, serving radius km, auto-create shipments toggle, preparation SLA hrs default 24, brand name search, WhatsApp users), Working hours.
- **Brands** `/brands` list (brand name with logo and default tick, warehouse name) and `/brands/brand-form?brandID=` detail: Brand Details (name, default warehouse, logo required, "Use as Default Brand" required), Shipping Portal (`portal.tryoto.com/shipping/<slug>`, return policy URL), Connected Sales Channels (store name, sales channel, Add New Row), Customize Header (homepage / shop / FAQ / contact URLs, languages, default language, background and text colour, preview), Customize Footer (address, contact phone, WhatsApp, email, seven social links, colours, preview), Order Settings (COD Order Confirmation, Click & Collect OTP Confirmation: account / enabled / disabled).
- OTO's own API calls were **not captured**, and by the owner's decision (2026-10-29) OTO is studied from its UI only: no network capture or probing. Endpoint names and payloads here are QBox's own design from the screens. `portal.tryoto.com` could not be opened from the browser tool, so the public portal pages were not inspected.

## Salla (docs.salla.dev)
- Branch object (create / list / details / update share it): https://docs.salla.dev/5394223e0 : `id, name, type (branch|warehouse), status, branch_code, location{lat,lng}, country, city, district, street, short_address, postal_code, building_number, additional_number, contacts{phone,whatsapp,telephone}, is_default, pickable, shippable, always_open, working_hours[{name,times[{from,to}]}], preparation_time_range{from,to:{value,unit}}`. Scope `branches.read` (Branch Details: https://docs.salla.dev/api-5394225). The List Branches page itself was not readable; `GET /branches` with `page` / `per_page` is assumed from the other list endpoints.
- Orders: https://docs.salla.dev/5394147e0 (scope `orders.read`). The schema has `order_branches[]`, `shipment_branch[]` (id, name, status, is_default, type) and `features.pickable`; the deprecated full example also has `shipping.branch_id` and `shipments[].ship_from.branch_id`. QBox reads the branch id from those places (`order_location_id`). **Not verified on a real order**: whether a pickup-from-branch order carries the branch there. Pickup-from-branch orders are not yet mapped to a QBox locker.
- Salla's help centre says an order with items in several branches is split into one shipment per branch.
- Owner to-do: enable `branches.read` in the Salla app (Partners portal), reconnect the demo store, then run `POST /api/v1/warehouses/sync-from-stores/`.

## Zid
- Searches found no Zid page for locations or order location (docs.zid.sa was not reachable). Nothing was built for Zid; the adapter method `list_branches` raises "not supported" for it.

## Decisions
- One brand per connected store; a brand has many stores. First brand is the default; a default brand cannot be un-defaulted or deleted while others exist.
- Portal link `<BRAND_PORTAL_BASE_URL>/<slug>/<key>`; the key is random per brand. Setting `BRAND_PORTAL_BASE_URL` (default `https://track.qbox.sa`) and the pages behind it are the owner's to-do.
- Brand logo is required through the API; a brand auto-created from a store has none until the merchant adds one (Salla does not give a logo).
