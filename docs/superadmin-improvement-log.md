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

## Candidate list for the next iterations
- Staff global search coverage (pickups, leads, help) and keyboard shortcuts.
- Merchant: branded tracking page extras (estimated delivery, return link), address validation at checkout, bulk actions.
- Super admin: settings hub (company profile, legal documents, holidays), saved views everywhere, notification preferences for staff, API/developer logs, scheduled exports (needs a recipient decision).
- Visual polish: dashboard density, consistent empty states, loading skeletons, dark mode check.
- Reliability: restore drill, index review for new list queries, load check.
