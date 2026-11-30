-- Dimensi produk, isinya sama dengan stg_products

CREATE OR REPLACE TABLE olist_mart.dim_products AS
SELECT
  product_id,
  category,
  name_length,
  description_length,
  photos_qty,
  weight_g,
  length_cm,
  height_cm,
  width_cm
FROM olist_staging.stg_products;
