-- dashboard_tables.sql
--
-- Definisi:
--   valid order      : status bukan canceled/unavailable dan punya minimal 1 item
--   revenue          : price item di order valid (0 untuk order lain), freight dipisah
--   delivered order  : status 'delivered' dan punya tanggal tiba (dibutuhkan untuk metrik telat dan review)
--   late             : tanggal tiba lebih lambat dari tanggal estimasi
--   periode          : 2017-01-01 sampai 2018-08-31


-- 1) dash_orders: satu baris per order
CREATE OR REPLACE TABLE olist_mart.dash_orders AS
WITH base AS (
  SELECT
    o.*,
    r.review_created_at,
    IF(o.order_status NOT IN ('canceled', 'unavailable') AND o.n_items IS NOT NULL, 1, 0) AS valid_order_flag,
    IF(o.order_status = 'delivered' AND o.is_late IS NOT NULL, 1, 0)                      AS delivered_flag
  FROM olist_mart.fct_orders AS o
  LEFT JOIN olist_staging.stg_order_reviews AS r USING (order_id)
  WHERE DATE(o.purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
)
SELECT
  order_id,
  customer_unique_id,
  customer_state,
  order_status,
  DATE(purchased_at)                        AS order_date,
  DATE_TRUNC(DATE(purchased_at), MONTH)     AS order_month,
  valid_order_flag,
  IF(valid_order_flag = 1, CAST(items_value AS FLOAT64), 0)   AS revenue,
  IF(valid_order_flag = 1, CAST(freight_value AS FLOAT64), 0) AS freight,
  delivered_flag,
  IF(delivered_flag = 1, IF(is_late, 1, 0), NULL)             AS late_flag,
  IF(delivered_flag = 1, delay_days, NULL)                    AS delay_days,
  IF(delivered_flag = 1, delivery_days, NULL)                 AS delivery_days,
  IF(delivered_flag = 1,
     CASE
       WHEN delay_days <= 0  THEN '1. On time or early'
       WHEN delay_days <= 3  THEN '2. Late 1-3 days'
       WHEN delay_days <= 7  THEN '3. Late 4-7 days'
       WHEN delay_days <= 14 THEN '4. Late 8-14 days'
       ELSE                       '5. Late 15+ days'
     END,
     NULL)                                                    AS delay_bucket,
  IF(delivered_flag = 1, review_score, NULL)                  AS review_score_delivered,
  IF(delivered_flag = 1 AND review_score IS NOT NULL,
     IF(review_score <= 2, 1, 0), NULL)                       AS low_score_flag,
  IF(delivered_flag = 1 AND review_score IS NOT NULL,
     IF(DATE(review_created_at) < DATE(delivered_at),
        'Before delivery date', 'On/after delivery date'),
     NULL)                                                    AS review_timing
FROM base;

-- 1b) Cek dash_orders. Seharusnya: valid_orders 97905, revenue sekitar 13449530
SELECT
  COUNT(*)                  AS orders_all_statuses,
  SUM(valid_order_flag)     AS valid_orders,
  ROUND(SUM(revenue), 0)    AS revenue,
  SUM(delivered_flag)       AS delivered_orders,
  COUNTIF(review_timing IS NOT NULL) AS delivered_with_review
FROM olist_mart.dash_orders;

-- 2) dash_order_items: satu baris per item di order valid (untuk halaman kategori dan seller)
CREATE OR REPLACE TABLE olist_mart.dash_order_items AS
SELECT
  order_id,
  order_item_id,
  seller_id,
  seller_state,
  customer_state,
  category,
  DATE(purchased_at)                    AS order_date,
  DATE_TRUNC(DATE(purchased_at), MONTH) AS order_month,
  CAST(price AS FLOAT64)                AS revenue,
  CAST(freight_value AS FLOAT64)        AS freight
FROM olist_mart.fct_order_items
WHERE order_status NOT IN ('canceled', 'unavailable')
  AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31';

-- 2b) Cek dash_order_items. Seharusnya revenue sekitar 13449530, sama dengan dash_orders
SELECT COUNT(*) AS items, ROUND(SUM(revenue), 0) AS revenue
FROM olist_mart.dash_order_items;

-- 3) dash_seller_performance: order delivered per seller, hanya seller dengan minimal 30 order.
--    Dihitung per pasangan seller dan order dulu supaya order dengan beberapa item dari seller yang sama dihitung sekali.
--    Kalau satu order berisi item dari beberapa seller, telatnya dihitung ke masing-masing seller.
CREATE OR REPLACE TABLE olist_mart.dash_seller_performance AS
WITH seller_orders AS (
  SELECT
    seller_id,
    order_id,
    ANY_VALUE(seller_state) AS seller_state,
    SUM(price)              AS revenue
  FROM olist_mart.fct_order_items
  GROUP BY seller_id, order_id
)
SELECT
  s.seller_id,
  SUBSTR(s.seller_id, 1, 8)                       AS seller_label,
  s.seller_state,
  COUNT(*)                                        AS delivered_orders,
  COUNTIF(o.is_late)                              AS late_orders,
  ROUND(100 * COUNTIF(o.is_late) / COUNT(*), 1)   AS late_pct,
  ROUND(AVG(o.review_score), 2)                   AS avg_review_score,
  ROUND(CAST(SUM(s.revenue) AS FLOAT64), 0)       AS revenue
FROM seller_orders AS s
JOIN olist_mart.fct_orders AS o USING (order_id)
WHERE o.order_status = 'delivered'
  AND o.is_late IS NOT NULL
  AND DATE(o.purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY s.seller_id, s.seller_state
HAVING COUNT(*) >= 30;

-- 3b) Cek: jumlah seller di tabel
SELECT COUNT(*) AS sellers FROM olist_mart.dash_seller_performance;

-- 4) dash_return_rates: return rate menurut pengalaman order pertama, dengan interval Wilson 95%
CREATE OR REPLACE TABLE olist_mart.dash_return_rates AS
WITH base AS (
  SELECT 'Delivery of first order' AS dimension, delivery_group AS group_name, 90 AS window_days,
         COUNTIF(eligible_90d) AS customers, COUNTIF(eligible_90d AND returned_90d) AS returned
  FROM olist_mart.mart_first_order_experience
  GROUP BY delivery_group
  UNION ALL
  SELECT 'Delivery of first order', delivery_group, 180,
         COUNTIF(eligible_180d), COUNTIF(eligible_180d AND returned_180d)
  FROM olist_mart.mart_first_order_experience
  GROUP BY delivery_group
  UNION ALL
  SELECT 'Review score of first order', review_group, 90,
         COUNTIF(eligible_90d), COUNTIF(eligible_90d AND returned_90d)
  FROM olist_mart.mart_first_order_experience
  WHERE review_group != 'No review'
  GROUP BY review_group
  UNION ALL
  SELECT 'Review score of first order', review_group, 180,
         COUNTIF(eligible_180d), COUNTIF(eligible_180d AND returned_180d)
  FROM olist_mart.mart_first_order_experience
  WHERE review_group != 'No review'
  GROUP BY review_group
),
rates AS (
  SELECT *, SAFE_DIVIDE(returned, customers) AS p, 1.96 AS z
  FROM base
)
SELECT
  dimension,
  group_name,
  window_days,
  customers,
  returned,
  ROUND(100 * p, 2) AS return_rate_pct,
  ROUND(100 * (p + z * z / (2 * customers)
               - z * SQRT(p * (1 - p) / customers + z * z / (4 * customers * customers)))
        / (1 + z * z / customers), 2) AS ci_low_pct,
  ROUND(100 * (p + z * z / (2 * customers)
               + z * SQRT(p * (1 - p) / customers + z * z / (4 * customers * customers)))
        / (1 + z * z / customers), 2) AS ci_high_pct
FROM rates;

-- 4b) Cek. Seharusnya 12 baris. Untuk 90 hari 'On time or early': 67774 customer, 781 kembali, 1.15%
SELECT * FROM olist_mart.dash_return_rates
ORDER BY dimension, window_days, group_name;
