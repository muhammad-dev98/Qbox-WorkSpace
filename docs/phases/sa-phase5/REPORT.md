# Super admin Phase 5: carriers and pricing (M6, M7)

Deployed by hand 2026-11-17: backend a87916d6, panel release cba869c-p5. Production backup first (`phase5-*.dump`). No migrations.

## What staff can do now
- **Carrier scorecards** (Shipping > Carrier scorecards): per carrier account over 7/30/90 days: booking failure rate, on-time delivery and average days, exceptions and claims, API error rate and slowest 5% of calls, with flags (many bookings fail, late deliveries, carrier API errors).
- **Kill switch:** switch a carrier account on or off from the scorecard with a reason of 10+ characters; audited; the last active carrier cannot be switched off. Quotes read the account's active flag, so a carrier that is off stops being quoted to merchants at once.
- **Margin report** (Shipping > Margin report): revenue (markup, platform fee, COD fee, less discount) against carrier cost, margin % and revenue per shipment, by carrier, merchant, lane (zone) or service, for 7/30/90 days. Live shipments only (test shipments excluded), VAT excluded.
- **Price simulator** (Shipping > Price simulator): prices one parcel as a merchant would be quoted (service, cities, weight, COD), showing carrier cost, markup, platform fee, COD fee, VAT, total, QBox revenue and margin. Stores nothing; each run is audited.
- **Approved pricing changes:** switch `pricing.changes_need_approval` (OFF). When on, editing a markup rule proposes the change (new approval kind "Change a shipping markup rule", finance maker and approver, solo owner mode applies) and the rule changes only when approved; both steps audited.

Already existed and reused: carrier accounts and tests, markup rules per merchant/carrier/zone with validity dates (customer-specific price lists), rate cards, versioned platform fee rule, carrier settlements and invoice-line matching (Finance), status and city mappings.

## Verification
- VPS tests: `superadmins.tests.test_phase5` plus route policy, retired routes and access gate: 25 of 25 OK (scorecard counts a booking, kill-switch rules and audit, margin by all four groupings, simulator stores nothing and is audited, pricing change applied directly when approval is off and proposed when on).
- Production spec `prod-superadmin-phase5.spec.ts` passed (scorecards, margin tabs, simulator run); `e2e-superadmin` disabled afterwards.
- Real finding from production data: the Aramex sandbox account shows 6.3% API errors over 397 calls in 7 days (flagged "Carrier API errors"). It is a UAT account.

## Not done or re-scoped
- Promotions with limits: not built here; coupons already exist as their own module (Phase 6 covers plans, trials and coupons).
- First-attempt delivery rate and damage rate per carrier: damage is shown as claims; first-attempt needs attempt history the platform does not keep yet.
- Margin by lane uses the pricing zone (same city, domestic, remote), not city pairs.
- Merchant-side notice when a carrier is switched off: the merchant simply stops seeing it in quotes (no banner).
