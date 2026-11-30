-- Satu baris per orang. Kota dan state diambil dari order terakhir

CREATE OR REPLACE TABLE olist_mart.dim_customers AS
SELECT
  c.customer_unique_id,
  c.city,
  c.state,
  c.zip_code_prefix
FROM olist_staging.stg_customers AS c
JOIN olist_staging.stg_orders AS o USING (customer_id)
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY c.customer_unique_id
  ORDER BY o.purchased_at DESC
) = 1;
