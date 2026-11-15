-- Phase 0 data checks. READ ONLY (run inside a read-only transaction). Usage: psql -v test=1 -f data-checks.sql   (test=1 includes test/UAT shipments; default 0 = live only)
\if :{?test} \else \set test 0 \endif
SET default_transaction_read_only = on;
\pset pager off

-- the set of paid shipment orders under test (a psql variable, so nothing is created in the database)
\set orders '(SELECT o.id, o.public_id, o.total_minor, o.fee_minor, o.tax_minor, o.created_at, s.id AS shipment_id, s.reference, coalesce(s.metadata->>\'environment\',\'LIVE\') AS env FROM commerce_order o JOIN commerce_ordershipment os ON os.order_id = o.id JOIN shipments_canonical_shipment s ON s.id = os.shipment_id WHERE o.status IN (\'PAID\',\'COMPLETED\',\'PARTIALLY_REFUNDED\') AND (:test = 1 OR coalesce(s.metadata->>\'environment\',\'LIVE\') <> \'UAT\')) p0_orders'

\echo '== 1. per month (Asia/Riyadh): dashboard (orders) = ledger = invoices'
SELECT to_char(o.created_at AT TIME ZONE 'Asia/Riyadh','YYYY-MM') AS month, count(*) AS orders,
       sum(o.total_minor) AS dashboard,
       sum(coalesce((SELECT sum(e.debit_minor) FROM financial_ledgerentry e JOIN financial_ledgertransaction t ON t.id=e.transaction_id WHERE t.idempotency_key='order-paid:'||o.id),0)) AS ledger,
       sum(coalesce((SELECT sum(CASE WHEN d.document_type='CREDIT_NOTE' THEN -d.total_minor ELSE d.total_minor END) FROM invoicing_taxdocument d WHERE d.source_id=o.id::text),0)) AS invoices
FROM (SELECT * FROM :orders) o GROUP BY 1 ORDER BY 1;

\echo '== 2. orders whose ledger total differs from the order total (should be none apart from pack/credit-covered ones, listed with why)'
SELECT o.reference, o.env, o.total_minor, coalesce(l.d,0) AS ledger_debits,
       CASE WHEN EXISTS (SELECT 1 FROM shipping_shipmentpackuse u WHERE u.shipment_id=o.shipment_id) THEN 'pack: money posted when the pack was bought' ELSE 'MISSING POSTING' END AS why
FROM (SELECT * FROM :orders) o LEFT JOIN LATERAL (SELECT sum(e.debit_minor) d FROM financial_ledgerentry e JOIN financial_ledgertransaction t ON t.id=e.transaction_id WHERE t.idempotency_key='order-paid:'||o.id) l ON true
WHERE coalesce(l.d,0) <> o.total_minor ORDER BY o.reference;

\echo '== 3. every paid booked order with a platform fee has exactly ONE platform-fee ledger line (booking posting + reclass posting together)'
WITH fee AS (
  SELECT o.id, o.reference, o.env, o.fee_minor,
    (SELECT count(*) FROM financial_ledgerentry e JOIN financial_ledgertransaction t ON t.id=e.transaction_id
      JOIN financial_ledgeraccount a ON a.id=e.account_id
      WHERE a.code='4200-PLATFORM-FEES' AND e.credit_minor>0
        AND ((t.reference_type='shipping.CarrierBooking' AND t.reference_id IN (SELECT b.id FROM shipping_carrierbooking b WHERE b.shipment_id=o.shipment_id)) OR (t.transaction_type='SHIPMENT_FEE_RECLASS' AND t.reference_id=o.id))) AS fee_lines
  FROM (SELECT * FROM :orders) o
  WHERE EXISTS (SELECT 1 FROM financial_ledgertransaction t WHERE t.idempotency_key IN (SELECT 'booking-posted:'||b.id FROM shipping_carrierbooking b WHERE b.shipment_id=o.shipment_id))
)
SELECT count(*) AS booked_paid_orders, count(*) FILTER (WHERE fee_lines = 1) AS exactly_one, count(*) FILTER (WHERE fee_lines = 0) AS none, count(*) FILTER (WHERE fee_lines > 1) AS more_than_one FROM fee;

\echo '== 4. no double 5 SAR: a quote never carries the fee in the markup AND in platform_fee_halalas; the Aramex rule has no fixed markup'
SELECT count(*) AS quotes_with_fee_and_500_markup FROM shipping_shipmentquote WHERE platform_fee_halalas > 0 AND markup_halalas >= platform_fee_halalas AND created_at > (SELECT created_at FROM shipping_feerule ORDER BY id LIMIT 1);
SELECT name, markup_bps, markup_fixed_halalas, platform_fee_halalas FROM shipping_shipmentpricingrule ORDER BY id;
SELECT id, scope, flat_halalas, valid_from, is_active FROM shipping_feerule ORDER BY id;

\echo '== 5. ledger integrity: unbalanced transactions (must be 0)'
SELECT count(*) AS unbalanced FROM (SELECT transaction_id FROM financial_ledgerentry GROUP BY 1 HAVING sum(debit_minor) <> sum(credit_minor)) x;
