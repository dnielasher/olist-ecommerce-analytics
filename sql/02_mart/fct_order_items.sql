-- Satu baris per item order. Info order dari fct_orders, kategori dari produk, state dari seller

CREATE OR REPLACE TABLE olist_mart.fct_order_items
CLUSTER BY category, seller_state AS
SELECT
  i.order_id,
  i.order_item_id,
  i.product_id,
  i.seller_id,
  o.customer_unique_id,
  o.customer_state,
  o.order_status,
  o.purchased_at,
  p.category,
  s.state AS seller_state,
  i.price,
  i.freight_value,
  i.price + i.freight_value AS item_gmv
FROM olist_staging.stg_order_items AS i
JOIN olist_mart.fct_orders AS o USING (order_id)
LEFT JOIN olist_staging.stg_products AS p USING (product_id)
LEFT JOIN olist_staging.stg_sellers  AS s USING (seller_id);
