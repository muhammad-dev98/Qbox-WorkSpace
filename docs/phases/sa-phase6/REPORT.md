# Super admin Phase 6: money and plans (M8 gaps, M9)

Deployed by hand 2026-11-17: backend 821ad2b9 (one new reversible migration, platform_core 0014), panels release ad40b52-p6 (super admin and merchant). Backup first (`phase6-*.dump`).

## What staff can do now
- **Ledger explorer** (Billing and finance > Ledger explorer): every double-entry transaction with its lines and source, search by text or id, type and date filters; accounts with debit, credit and balance; trial balance ("The ledger balances", entries, totals). Read only.
- **Month-end close**: checklist per month (ledger balanced, no open finance alerts, gateway settlement lines matched, no refund waiting, carrier invoices reconciled, no approval open, no COD held over 30 days, subscriptions in collection), sign-off with a note (an explanation of 20+ characters is needed when a blocking check is not clear), reopen with a reason, history kept; every step audited.
- **VAT report** per month (shipping and subscriptions; taxable, VAT, total) with CSV export (audited); live data only.
- **COD ageing**: cash held by carriers and by QBox in 0-7, 8-14, 15-30 and over 30 day buckets.
- **Collections**: subscriptions past due or lapsed with days overdue, amount, last reminder and pause date.
- **Plans and entitlements** (Billing and finance > Plans and entitlements): choose the modules each plan includes (shipping; sales channels and stores), per-merchant exceptions (allow or block, reason, optional end date), everything audited. Switch `plans.entitlements_enabled` (OFF): until on, merchants can use everything; a plan with no module chosen includes everything; the merchant access gate refuses an excluded module with `MODULE_NOT_IN_PLAN` only in ENFORCE mode (DRY_RUN records it).
- **Merchant panel**: a banner tells a merchant which modules their plan does not include, with a link to plans (shown only when entitlements are on and something is locked); `GET merchant-plan/entitlements/` is open at every access stage.

## Verification
- VPS tests: `superadmins.tests.test_phase6` 8 of 8 OK, plus route policy, retired routes and access gate (28 tests) in the first run. Bugs found by the tests and fixed before sign-off: a logging field named `module` collided with Python's LogRecord and would have crashed the gate once entitlements were on.
- Production spec `prod-superadmin-phase6.spec.ts` passed; ledger, close checklist, VAT, COD ageing, collections and plans pages read on production; `e2e-superadmin` disabled afterwards.
- Real findings on production data: the ledger balances (272 entries, 11,868.90 SAR each side); 22 open finance alerts block the November close; one active plan ("Merchant Annual", price 0.00 SAR, 0 subscribers).

## Not done or re-scoped
- Credit notes: not built here (already issued from the merchant billing documents); dunning actions (send reminder) are not triggered from the desk, only listed, to avoid messaging real merchants.
- Only two modules are enforceable today (shipping, sales channels), because the gate knows only those API areas. More modules need their API areas classified first.
- Trials, coupons and usage billing already exist as separate screens (Billing controls, Pricing and tiers); they are not merged into the plan builder.
- Plans and add-ons pricing editor stays in Billing controls (prices are versioned and money-gated).
