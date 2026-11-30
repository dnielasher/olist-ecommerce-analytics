CREATE OR REPLACE TABLE olist_staging.stg_sellers AS
SELECT
  seller_id,
  LPAD(CAST(seller_zip_code_prefix AS STRING), 5, '0') AS zip_code_prefix,
  INITCAP(TRIM(seller_city))  AS city,
  UPPER(TRIM(seller_state))   AS state
FROM olist_raw.sellers;
