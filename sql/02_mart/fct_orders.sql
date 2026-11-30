-- Satu baris per order. Item dan pembayaran diringkas per order dulu supaya join tidak menggandakan baris

CREATE OR REPLACE TABLE olist_mart.fct_orders
CLUSTER BY customer_state, order_status AS
WITH items AS (
  SELECT
    order_id,
    COUNT(*)                  AS n_items,
    COUNT(DISTINCT seller_id) AS n_sellers,
    SUM(price)                AS items_value,
    SUM(freight_value)        AS freight_value
  FROM olist_staging.stg_order_items
  GROUP BY order_id
),
payments AS (
  SELECT
    order_id,
    SUM(payment_value)        AS payment_value,
    MAX(payment_installments) AS max_installments,
    ARRAY_AGG(payment_type ORDER BY payment_value DESC LIMIT 1)[OFFSET(0)] AS main_payment_type
  FROM olist_staging.stg_order_payments
  GROUP BY order_id
)
SELECT
  o.order_id,
  c.customer_unique_id,
  c.state AS customer_state,
  c.city  AS customer_city,
  o.order_status,
  o.purchased_at,
  o.approved_at,
  o.shipped_at,
  o.delivered_at,
  o.estimated_delivery_at,
  i.n_items,
  i.n_sellers,
  i.items_value,
  i.freight_value,
  i.items_value + i.freight_value AS gmv,
  p.payment_value,
  p.max_installments,
  p.main_payment_type,
  r.review_score,
  TIMESTAMP_DIFF(o.delivered_at, o.purchased_at, DAY)                 AS delivery_days,
  DATE_DIFF(DATE(o.delivered_at), DATE(o.estimated_delivery_at), DAY) AS delay_days,
  DATE(o.delivered_at) > DATE(o.estimated_delivery_at)                AS is_late
FROM olist_staging.stg_orders AS o
LEFT JOIN olist_staging.stg_customers AS c USING (customer_id)
LEFT JOIN items AS i USING (order_id)
LEFT JOIN payments AS p USING (order_id)
LEFT JOIN olist_staging.stg_order_reviews AS r USING (order_id);
