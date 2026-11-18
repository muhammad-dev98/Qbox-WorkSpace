# Improvement loop log (after the 8 phases)

Started 2026-11-17. The owner asked for an open-ended loop: audit both panels end to end in the browser, research what an industry-grade logistics product still needs, build it, deploy by hand, verify, repeat. Decisions for the owner are collected at the end.

## Iteration 1: audit and Batch A
**Audit method:** `e2e-prod/prod-audit.spec.ts` crawls every page of both panels on production with the test accounts and records console errors, failed API calls, horizontal overflow, controls with no accessible name and empty titles, at desktop and phone width and in Arabic.
**Findings and fixes**
- Every super admin page overflowed by 71 px at phone width (search box in the top bar): the search is now an icon on phones.
- Every merchant page asked for `merchants/kyb/current/` (a 404 for a merchant with no application): the check is remembered per session.
- One unlabeled CSV file input (customers import): labelled.
- Desktop crawl of 50 super admin pages and Arabic crawl: no findings.
**Research (shipping platforms):** merchants expect a white-label tracking page and returns portal, COD visibility, deep reporting and workflow automation; operators expect content control, dispatch, team metrics and exports.
**Built (Batch A, 2026-11-17):** announcements and help centre (staff write English and Arabic; merchants see live announcements as a banner and read published articles in Support), pickup desk (late and waiting pickups, confirm with the carrier reference, cancel), team performance (open, late, resolved, average times per person), report builder (data sets, columns, filters, preview, CSV export, saved reports; no personal data). Backend 6608e898 (migration 0017), VPS tests 5 of 5, production spec `prod-batch-a.spec.ts` passed.

## Iteration 2 (2026-11-18)
- **Audit re-run:** super admin phone width 0 findings (was 50 of 50); merchant desktop and phone down to the first-load KYB 404 for a merchant without an application.
- **Found by the crawl:** the merchant Payouts page called removed endpoints (`payouts/merchant/...`, two 404s per visit). The dead menu item is gone and the old address redirects to Payments and invoices. The Activity tabs overflowed by 5 px on phones: they now scroll.
- **Batch B:** Settings hub (all 211 runtime settings: grouped, searchable, typed editors, reason required, reset to default, money settings go to approval), staff shipment controls (re-book only while the order is still paid; cancel directly when unpaid, proposed for a second approver when paid because it refunds; bulk up to 50 with a result per shipment) in the Exceptions desk, public tracking page with carrier and expected delivery day, Control tower work list now includes pickups, webhooks, data requests, collections, finance alerts and leads, Ctrl K finds QBoxes (opens Fleet), pickups, leads and help articles.
- **Regression:** every production spec (phases 1-8, support flow, Batch A, Batch B) passes; the superadmins backend suite is 119 tests, all green after one stale test was updated (switch list).
- **Lesson:** a run of 20 sign-ins triggers the login "wait before requesting another code" limit; specs retry after a pause.

## Candidate list for the next iterations
- Staff global search coverage (pickups, leads, help) and keyboard shortcuts.
- Merchant: branded tracking page extras (estimated delivery, return link), address validation at checkout, bulk actions.
- Super admin: settings hub (company profile, legal documents, holidays), saved views everywhere, notification preferences for staff, API/developer logs, scheduled exports (needs a recipient decision).
- Visual polish: dashboard density, consistent empty states, loading skeletons, dark mode check.
- Reliability: restore drill, index review for new list queries, load check.

## Iteration 3 (2026-11-18): Legal and calendar
- **Built:** Legal documents (terms, privacy, SLA, COD terms, carrier terms) with English and Arabic text, version numbers, drafts, a start date, and a publish step that needs a reason. A published version is final (edit and discard return 409); a change is a new version. Merchants read the version in force (and see when the next one starts) in Support. Company calendar: public holidays, carrier closures and QBox closures; the ones marked for merchants show under "Coming up" in Support. Every action is audited.
- **Deployed by hand:** backend edf84d80 (migration 0018, backup 14.9 MB first), super admin `3c1-bc`, merchant `3c1-bm`. VPS tests 3 of 3 OK. Production spec `prod-batch-c.spec.ts` passed (it never publishes a legal text, because a published version cannot be removed).

## Iteration 4 (2026-11-18): Developer API desk
- **Audit re-run on the new pages:** Legal and calendar at phone width and in Arabic, and the merchant Support page at phone width: no findings except the known first-load KYB 404 for a merchant without an application (still open; the fix needs an API contract change).
- **Built:** Developer API desk (super admin): merchants' API keys (name, prefix, scopes, last used; never the secret), webhook endpoints (address host only, last 24 hours sent and failed, failing first) and delivery results (no payloads). Staff can revoke a key or switch an endpoint off or on, each with a reason of 10+ characters, audited. Overview shows active keys, keys unused for 30 days, failing endpoints and the 24-hour success rate.
- **Deployed by hand:** backend 16775ec2 (no migration; backup 14.9 MB first), super admin `4d1-bc`. VPS tests 5 of 5 OK. Production spec `prod-batch-d.spec.ts` (read only) passed.

## Iteration 5 (2026-11-18): Saved views on every main list, index review
- **Saved views:** the merchant list already had named filter sets. They now work on the Ledger, Pickup desk, Claims desk, Support desk, Fleet, Field work and Leads lists too (one set per list, kept in the staff member's browser, a convenience only). Super admin `5e1-bc`; production spec `prod-batch-e.spec.ts` passed; the Fleet/Field and money specs (phases 4 and 5) still pass.
- **Index review (read only on production):** the largest tables are the sales channel audit trail (54k rows) and sync runs (53k); every table behind the new desks has under 8,000 rows, so the new list queries need no extra index today. Worth revisiting when webhook deliveries or carrier API calls pass roughly 100k rows.

## Iteration 6 (2026-11-18): Colour contrast (accessibility)
- **Audit extended:** the crawler now measures text contrast (light and dark, `AUDIT_DARK=1`) against WCAG AA (4.5:1, 3:1 for large text).
- **Finding:** the "subtle" text colour (stat hints, table headers, chart axes, 72 places across both panels) was 3.0 to 3.2:1 in light mode and 3.9 to 4.4:1 in dark mode.
- **Fix:** one change in the shared design system (`--qbox-foreground-subtle`: light `#667085`, dark `#868c9b`, all surfaces now 4.7 to 6:1). Super admin `6f1-bc`, merchant `6f1-bm`.
- **Result:** 10 super admin pages and 12 merchant pages, light and dark: no contrast findings. Remaining merchant finding is the known first-load KYB 404.

## Iteration 7 (2026-11-18): Full contrast crawl
- **Method:** every route of both panels in dark mode (51 super admin pages, 53 merchant pages), then the merchant panel at phone width in Arabic and dark.
- **Findings and fixes:** the "Active" pill in Warehouses used the plain success colour (3.3:1 on dark): it now uses the AA-safe text token; the owner-share total in the onboarding wizard used plain success/danger colours for text: now the text tokens. Super admin `7g1-bc`, merchant `7g1-bm`.
- **Result:** super admin 51 of 51 clean; merchant: no contrast, overflow or labelling findings in any mode; only the known first-load KYB 404 remains.
