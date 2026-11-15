-- Masks personal data and drops secrets in a COPY of the production database. Runs ONLY inside the staging database.
-- Safe to run twice. Aborts unless the connected database is qbox_staging (so it can never touch production by mistake).
\set ON_ERROR_STOP on
DO $$ BEGIN
  IF current_database() <> 'qbox_staging' THEN RAISE EXCEPTION 'refusing to mask %: this script runs only on qbox_staging', current_database(); END IF;
END $$;

BEGIN;
-- kind: email | phone | name | text | json | lat | lon | ip | secret | iban | number
CREATE OR REPLACE FUNCTION pg_temp.mask(t text, c text, kind text) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE dt text; ml int; expr text; n bigint;
BEGIN
  SELECT data_type, character_maximum_length INTO dt, ml FROM information_schema.columns WHERE table_schema='public' AND table_name=t AND column_name=c;
  IF dt IS NULL THEN RAISE NOTICE 'skip %.% (missing)', t, c; RETURN; END IF;
  expr := CASE
    WHEN kind='secret' AND dt IN ('character varying','text') AND c ~ '(hash|digest|salt|token)$' THEN '''masked-''||md5(ctid::text||' || quote_literal(c) || ')'  -- unique columns need a distinct dead value
    WHEN kind='secret' AND dt IN ('character varying','text') THEN quote_literal('')
    WHEN kind='secret' AND dt='jsonb' THEN quote_literal('{}')||'::jsonb'
    WHEN kind='secret' AND dt='bytea' THEN '''''::bytea'
    WHEN kind='email' THEN '''masked-''||substr(md5(ctid::text),1,10)||''@example.test'''
    WHEN kind='phone' THEN '''05''||lpad((((''x''||substr(md5(ctid::text),1,15))::bit(60)::bigint) % 100000000)::text,8,''0'')'
    WHEN kind='name' THEN '''Masked ''||substr(md5(ctid::text),1,6)'
    WHEN kind='text' AND dt IN ('character varying','text') THEN '''Masked address ''||substr(md5(ctid::text),1,6)'
    WHEN kind='text' AND dt='jsonb' THEN '''{"city":"Riyadh","masked":true}''::jsonb'
    WHEN kind='iban' THEN '''SA00MASKED''||substr(md5(ctid::text),1,12)'
    WHEN kind='number' THEN '''0000''||substr(md5(ctid::text),1,8)'
    WHEN kind='lat' AND dt IN ('character varying','text') THEN '''24.7136'''
    WHEN kind='lon' AND dt IN ('character varying','text') THEN '''46.6753'''
    WHEN kind='lat' THEN '24.7136'
    WHEN kind='lon' THEN '46.6753'
    WHEN kind='ip' THEN '''127.0.0.1''::inet'
    ELSE NULL END;
  IF expr IS NULL THEN RAISE NOTICE 'skip %.% (type %, kind %)', t, c, dt, kind; RETURN; END IF;
  IF ml IS NOT NULL AND dt IN ('character varying') THEN expr := 'left(' || expr || ',' || ml || ')'; END IF;  -- short columns (short addresses are 8 characters)
  IF kind IN ('lat','lon') AND dt NOT IN ('numeric','double precision','character varying','text') THEN RAISE NOTICE 'skip %.% (type %)', t, c, dt; RETURN; END IF;
  IF kind='ip' AND dt NOT IN ('inet') THEN RAISE NOTICE 'skip %.% (type %)', t, c, dt; RETURN; END IF;
  EXECUTE format('UPDATE %I SET %I = %s', t, c, expr);
  GET DIAGNOSTICS n = ROW_COUNT; RAISE NOTICE 'masked %.% (% rows)', t, c, n;
END $f$;

-- people
SELECT pg_temp.mask('accounts_customuser','email','email'), pg_temp.mask('accounts_customuser','first_name','name'), pg_temp.mask('accounts_customuser','last_name','name'),
       pg_temp.mask('accounts_customuser','name','name'), pg_temp.mask('accounts_customuser','phone_number','phone'), pg_temp.mask('accounts_customuser','verification_token','secret'),
       pg_temp.mask('accounts_customuser','password','secret');
SELECT pg_temp.mask('staff_customstaff','email','email'), pg_temp.mask('staff_customstaff','first_name','name'), pg_temp.mask('staff_customstaff','last_name','name'),
       pg_temp.mask('staff_customstaff','name','name'), pg_temp.mask('staff_customstaff','phone_number','phone'), pg_temp.mask('staff_customstaff','password','secret');
SELECT pg_temp.mask('accounts_accountinvitation','email','email'), pg_temp.mask('activity_log_activitylog','staff_name','name');
SELECT pg_temp.mask('customers_customers',c,k) FROM (VALUES ('email','email'),('first_name','name'),('last_name','name'),('full_name','name'),('name','name'),('phone_number','phone'),('secondary_phone_number','phone'),('address','text')) v(c,k);
SELECT pg_temp.mask('merchant_customers_customer',c,k) FROM (VALUES ('email','email'),('first_name','name'),('last_name','name'),('phone_e164','phone'),('secondary_phone_e164','phone')) v(c,k);
SELECT pg_temp.mask('merchant_customers_customeraddress',c,k) FROM (VALUES ('district','text'),('street','text'),('short_address','text'),('latitude','lat'),('longitude','lon')) v(c,k);
SELECT pg_temp.mask('channel_orders_channelorder',c,k) FROM (VALUES ('recipient_name','name'),('recipient_phone','phone'),('address','text')) v(c,k);
SELECT pg_temp.mask('shipments_shipmentparty',c,k) FROM (VALUES ('email_snapshot','email'),('phone_snapshot','phone'),('name_snapshot','name'),('address_snapshot','text')) v(c,k);
SELECT pg_temp.mask('shipments_deliveryendpoint','address_snapshot','text');
SELECT pg_temp.mask('shipping_returnrequest',c,k) FROM (VALUES ('customer_phone','phone'),('bank_iban_enc','secret'),('bank_iban_last4','number')) v(c,k);
SELECT pg_temp.mask('warehouses_warehouse',c,k) FROM (VALUES ('sender_email','email'),('sender_mobile','phone'),('sender_name','name'),('address','text'),('street','text'),('district','text'),('short_address','text'),('latitude','lat'),('longitude','lon')) v(c,k);
SELECT pg_temp.mask('sales_channels_returnportal',c,k) FROM (VALUES ('contact_email','email'),('contact_phone','phone'),('address','text')) v(c,k);
SELECT pg_temp.mask('commerce_billingprofile','invoice_email','email'), pg_temp.mask('emailing_emailsuppression','email','email');
SELECT pg_temp.mask('commerce_hardwareorder',c,k) FROM (VALUES ('site_address','text'),('site_short_address','text')) v(c,k);
SELECT pg_temp.mask('sites_site',c,k) FROM (VALUES ('address','text'),('short_address','text'),('latitude','lat'),('longitude','lon')) v(c,k);
SELECT pg_temp.mask('sites_siteaddresschange',c,k) FROM (VALUES ('address','text'),('previous_address','text'),('short_address','text'),('previous_short_address','text')) v(c,k);
SELECT pg_temp.mask('hardware_devices_deviceaddress',c,k) FROM (VALUES ('address1','text'),('address2','text'),('street','text'),('street_ar','text'),('district','text'),('district_ar','text'),('short_address','text'),('latitude','lat'),('longitude','lon')) v(c,k);
SELECT pg_temp.mask('locations_address',c,k) FROM (VALUES ('full_address','text'),('short_address','text'),('latitude','lat'),('longitude','lon')) v(c,k);
SELECT pg_temp.mask('factory_ops_installationorder','target_address','text'), pg_temp.mask('factory_ops_installationhandover','signature_evidence','secret');
-- bank, tax and business identity
SELECT pg_temp.mask('accounts_billingdetails',c,k) FROM (VALUES ('account_holder_name','name'),('account_number','number'),('iban','iban'),('bank_name','name')) v(c,k);
SELECT pg_temp.mask('accounts_storedetails',c,k) FROM (VALUES ('address','text'),('store_api_key','secret')) v(c,k);
SELECT pg_temp.mask('merchants_businessidentity','legal_name','name'), pg_temp.mask('merchants_taxprofile','vat_number','number');
SELECT pg_temp.mask('payment_method_paymentmethod','cardholder_name','name'), pg_temp.mask('payment_method_paymentmethod','gateway_payment_token','secret');
-- network identifiers
ALTER TABLE platform_core_auditevent DISABLE TRIGGER USER;  -- append-only in production; in this copy only the network address of each event is masked
SELECT pg_temp.mask(t,'ip_address','ip') FROM (VALUES ('activity_log_activitylog'),('activity_logs_staffactivitylog'),('financial_cardconsent'),('merchants_agreementacceptance'),('platform_core_auditevent'),('verification_verificationchallenge'),('hardware_devices_hardwaredevice')) v(t);
ALTER TABLE platform_core_auditevent ENABLE TRIGGER USER;
-- secrets and credentials: nothing in staging can reach a real store, carrier, bank or device
SELECT pg_temp.mask('sales_channels_storecredential',c,'secret') FROM (VALUES ('access_token_enc'),('manager_token_enc'),('refresh_token_enc')) v(c);
SELECT pg_temp.mask('sales_channels_webhookinboxevent','secrets_enc','secret'), pg_temp.mask('sales_channels_channelclaimtoken','token_hash','secret'), pg_temp.mask('sales_channels_channellinkintent','secret_hash','secret');
SELECT pg_temp.mask('financial_savedcard','token_encrypted','secret'), pg_temp.mask('merchant_api_merchantapikey','secret_hash','secret'), pg_temp.mask('merchant_api_webhookendpoint','secret_enc','secret');
SELECT pg_temp.mask('invoicing_egsunit','sealed_private_key','secret');
SELECT pg_temp.mask('notifications_pushdevice','token','secret'), pg_temp.mask('accounts_blacklistedtoken','token','secret');
SELECT pg_temp.mask('hardware_devices_devicecredential',c,'secret') FROM (VALUES ('secret_hash'),('secret_salt'),('secret_reference')) v(c);
SELECT pg_temp.mask('hardware_devices_devicemqttauth',c,'secret') FROM (VALUES ('mqtt_password_hash'),('mqtt_password_salt')) v(c);
SELECT pg_temp.mask('mqtt_users',c,'secret') FROM (VALUES ('password_hash'),('password_salt')) v(c);
SELECT pg_temp.mask('factory_ops_factorystationcredential',c,'secret') FROM (VALUES ('secret_hash'),('secret_salt')) v(c);
SELECT pg_temp.mask('hardware_devices_devicecommand','encrypted_secrets','secret'), pg_temp.mask('cameras_cameralivesession','publish_credential_hash','secret');
SELECT pg_temp.mask(t,c,'secret') FROM (VALUES ('shipments_carrieraccount','credential_reference'),('shipments_carrieraccount','credentials_secret_name')) v(t,c);
SELECT pg_temp.mask(t,'token_hash','secret') FROM (VALUES ('verification_verificationcapability'),('shipping_returnlink'),('accounts_merchantdocumentuploadlink'),('cameras_cameralivesession'),('shipments_qboxaccesssession'),('hardware_devices_relayenrollmenttoken')) v(t);
SELECT pg_temp.mask('verification_verificationchallenge','code_hash','secret'), pg_temp.mask('shipments_driverportalsession','key_hash','secret'), pg_temp.mask('shipping_lockerscan','token_digest','secret');

-- staging must not talk to anything real: stores disabled, carrier accounts on their sandbox, sales channels not connected
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='shipments_carrieraccount' AND column_name='environment') THEN
    UPDATE shipments_carrieraccount SET environment='UAT';
  END IF;
END $$;
COMMIT;
