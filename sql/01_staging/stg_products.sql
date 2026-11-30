CREATE OR REPLACE TABLE olist_staging.stg_products AS
SELECT
  p.product_id,
  COALESCE(t.product_category_name_english,
           p.product_category_name,
           'unknown') AS category,
  p.product_name_lenght        AS name_length,         -- typo di sumber: "lenght"
  p.product_description_lenght AS description_length,  -- typo di sumber
  p.product_photos_qty         AS photos_qty,
  p.product_weight_g           AS weight_g,
  p.product_length_cm          AS length_cm,
  p.product_height_cm          AS height_cm,
  p.product_width_cm           AS width_cm
FROM olist_raw.products p
LEFT JOIN olist_raw.category_translation t
  ON p.product_category_name = t.product_category_name;
