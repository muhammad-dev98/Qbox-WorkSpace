# Super admin Phase 3: shipment operations and support (2026-11-17)

Plan: [superadmin-phases.md](../../superadmin-phases.md), Phase 3. Modules: M4 Shipment operations, M5 Claims, disputes and support desk. Deployed by hand.

## What shipped
| Area | Where | Notes |
|---|---|---|
| Exceptions desk (M4) | `/shipping/exceptions`; `GET/POST admin/exceptions/` | Live shipments by problem group (delivery exceptions, failed bookings, stopped, pickup late) with counts per group, the carrier error and how long each waits. Every shipment shows its open case (number, status, assignee, deadline). Select shipments and "Open cases": one EXCEPTION case per shipment without one (up to 50), priority by waiting time, due in 24 hours; never a second case for the same shipment. |
| Shipment operations (M4) | Shipments > shipment detail > "Claims and cases"; `GET admin/shipments/<id>/ops/` | Claims, cases and the COD record of the shipment with an "Open a case" button, next to the bookings, operations tasks, timeline and charge that were already there. |
| Support requests (M5) | Merchant panel > Support > My requests; `merchant-support/requests/` | A merchant opens a request (category, optional shipment number), follows the conversation and replies. They see only their own requests and public replies, never internal notes or the handler. Open requests are capped at 10; a closed request reopens by reply for 14 days. Reachable at every verification stage. |
| Support desk (M5) | `/support-desk` | All merchant requests and claim cases: unanswered, waiting on (carrier / merchant / finance / another team), category (lost, damaged, weight dispute, COD mismatch, payment, account, QBox, other), priority, deadline. The case window has internal notes and public replies (the merchant gets a notification), saved replies in Arabic and English, and links to the merchant and the shipment. First-response deadline `support.first_response_hours` (default 4). |
| Claims desk (M5) | `/claims`; `admin/claims/` | Queue oldest first with stats; one claim with description, private evidence (every opening is audited), decision and history; start review, approve (amount up to the claim, explanation of 10+ characters, merchant is told), reject. Payout is only a proposal for a second approver and only while `shipping.claims_payouts_enabled` is on. |
| Control tower | Needs-a-person list | Support requests waiting for us, first replies overdue, claims to review. |

## Re-scoped on purpose
- **Manual status override, bulk cancel and bulk re-book:** they change carrier-confirmed state or move money; they need ledger-safe transitions, maker-checker and carrier reconciliation, so they belong to Phase 5 (Carriers and contracts). Today staff act on a shipment through the existing operations tasks and the new cases.
- **Claim payouts:** paying a claim credits the merchant's QBox credit balance, which is switched off (QBox has no wallets). Payouts stay OFF; approving records the decision and tells the merchant. A refund-to-original-payment path for claims is wired with Phase 6 (Finance).
- **Refunds in the merchant's payments:** follows from the point above.

## Known gaps
- Claim evidence upload and the merchant's claim screens existed before; this phase added the staff side only.
- The merchant's shipment page does not yet show the support request linked to that shipment.

## Verification
Checked on 2026-11-17 (deployed commit d91c31c1, panels release 329ec3c-p3).

**Tests on the VPS (targeted, throttled):**
- `superadmins`, route policy, retired routes, access gate: 65 tests; the two problems were a wrong test label and a claim-payout test expecting 503 (the service refuses with 409). Test fixed.
- Re-run of `superadmins.tests.test_phase3` + `merchants.tests.test_access_gate`: Phase 3 tests passed; the access gate found 3 unclassified route groups (`platform-notice`, `packing`, `staff-security`), now classified.
- Access gate after the fix: 11 tests OK.

**Browser, by reading (production, super admin):** Support desk (stats, filters, saved replies; one saved reply created), Claims desk (empty state, 0 open), Exceptions desk (four group tabs, all 0). Production has no live claims or exceptions, so only empty states could be checked there.

**Production specs (test accounts, no screenshots):**
- The test merchant had gone missing; `qbox_test_accounts create` re-created only that account and the credentials were merged into the gitignored `.env.e2e` (nothing printed).
- `prod-support-flow.spec.ts`: 4 of 4 passed. The merchant opened a request, staff saw it, an internal note stayed hidden from the merchant, a public reply reached the merchant, the merchant answered, staff resolved it.
- `prod-superadmin-phase3.spec.ts`: passed.
- `e2e-superadmin` confirmed OFF afterwards.
