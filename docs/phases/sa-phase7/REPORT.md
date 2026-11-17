# Super admin Phase 7: connect and communicate (M12, M13, M15)

Deployed by hand 2026-11-17: backend 3fc97a54 (migration platform_core 0015), panel release f4c1945-p7. Backup first (`phase7-*.dump`).

## What staff can do now
- **Integrations** (Integrations): stores by platform and status, stores needing attention (reconnect, paused sync, error), webhook inbox (failed, waiting, ignored, bad signature) without raw bodies, **replay** of a failed or ignored webhook with a reason (never for an invalid signature; audited), failed or paused sync runs.
- **Messages** (Messages): every in-app message QBox sends with category, wording, placeholders, sent and read counts for 7/30/90 days, and a preview. Nothing is sent from the desk.
- **Risk and trust** (Risk and trust): recipient **blocklist** (phone or email, reason, lift with reason, phones masked in the list, audited); booking a shipment to a blocked recipient is refused while `risk.blocklist_enabled` (OFF) is on. **Data protection (PDPL) requests** (access, erasure, correction) are cases of kind Compliance with a 30-day deadline, shown with due date and overdue flag.

## Verification
- VPS tests: `superadmins.tests.test_phase7` 5 of 5 plus route policy, retired routes, access gate (31 tests with Phase 8): OK. Test fixes only (preview wording); no product bug found.
- Production spec `prod-superadmin-phase7.spec.ts` passed; `e2e-superadmin` disabled afterwards.

## Not done or re-scoped
- Template editing and test-send to an allow-list: the message texts are code constants (English only) and the in-app bell is the only channel recorded; editing them and Arabic wording need a template store, and sending test messages is blocked by the no-messages-to-real-recipients rule. The desk is read and preview only.
- SMS, email and push delivery logs: only in-app notifications are counted; email queue stats are in Platform operations.
- API keys and rate limits per merchant: not built (no merchant API key model to manage).
- Fraud rules, velocity limits, address risk and suspicious-payment review: only the blocklist is built; the merchant daily shipment limit stays in Shipping controls.
- The blocklist refuses at booking time, after payment; the existing failed-booking path decides the refund.
