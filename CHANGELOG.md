# Changelog

## Phase 0 — Trust the numbers (2026-11-15)
- Platform fee: new versioned `FeeRule` (global flat 500 halalas, valid_from); every merchant quote on every carrier carries it in `platform_fee_halalas`; the 500 halala markup is removed from the Aramex rule (migration `shipping.0041`, reversible). The merchant sees Shipping, Platform fee and VAT as separate lines.
- One reader of "what was charged" (`shipping/services/charges.py`) replaces `paid_with()`: card, saved card, credit, pack, refunded, partly refunded, unpaid, not chargeable. Used by the merchant shipment rows/detail, the back-office shipment list and the merchant charge history.
- Test (UAT) shipments are out of every revenue/KPI figure by default (merchant dashboard, super admin dashboard, Revenue page, merchant workspace); super admin has "Include test data" with a TEST badge.
- Super admin: Revenue reconciliation (dashboard vs ledger vs invoices vs Moyasar, drill-down) and Money flags (audit trail).
- Merchant: "Payments and invoices" is the ledger-based charge history with CSV export; prepaid packs and the credit balance are closed behind `shipping.packs_enabled` / `shipping.credit_balance_enabled` (OFF) and their screens hidden.
- Backfill: `manage.py backfill_platform_fee_ledger` (dry run by default, idempotent).
- Staging stack on the VPS (`docker-compose.staging.yml`, masked copy of production, never connected to the production database).
