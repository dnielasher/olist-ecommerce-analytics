CREATE OR REPLACE TABLE olist_staging.stg_customers AS
SELECT
  customer_id,
  customer_unique_id,
  LPAD(CAST(customer_zip_code_prefix AS STRING), 5, '0') AS zip_code_prefix,
  INITCAP(TRIM(customer_city))  AS city,
  UPPER(TRIM(customer_state))   AS state
FROM olist_raw.customers;
