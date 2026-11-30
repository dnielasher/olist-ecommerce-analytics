-- Dimensi seller, isinya sama dengan stg_sellers

CREATE OR REPLACE TABLE olist_mart.dim_sellers AS
SELECT
  seller_id,
  city,
  state,
  zip_code_prefix
FROM olist_staging.stg_sellers;
