-- Tes untuk layer mart

-- 1) Jumlah baris fct_orders harus sama dengan stg_orders, dan tidak ada order dobel
SELECT
  (SELECT COUNT(*) FROM olist_staging.stg_orders) AS stg_orders,
  (SELECT COUNT(*) FROM olist_mart.fct_orders)    AS fct_orders,
  (SELECT COUNT(DISTINCT order_id) FROM olist_mart.fct_orders) AS fct_orders_distinct;

-- 2) Jumlah baris fct_order_items harus sama dengan stg_order_items
SELECT
  (SELECT COUNT(*) FROM olist_staging.stg_order_items) AS stg_items,
  (SELECT COUNT(*) FROM olist_mart.fct_order_items)    AS fct_items;

-- 3) Total price harus sama di staging dan di kedua tabel fakta
SELECT
  (SELECT SUM(price)       FROM olist_staging.stg_order_items) AS stg_price,
  (SELECT SUM(price)       FROM olist_mart.fct_order_items)    AS fct_items_price,
  (SELECT SUM(items_value) FROM olist_mart.fct_orders)         AS fct_orders_items_value;

-- 4) dim_customers: jumlah baris harus sama dengan jumlah customer_unique_id
SELECT COUNT(*) AS n, COUNT(DISTINCT customer_unique_id) AS n_distinct
FROM olist_mart.dim_customers;

-- 5) dim_products dan dim_sellers tidak boleh kehilangan baris
SELECT
  (SELECT COUNT(*) FROM olist_staging.stg_products) AS stg_products,
  (SELECT COUNT(*) FROM olist_mart.dim_products)    AS dim_products,
  (SELECT COUNT(*) FROM olist_staging.stg_sellers)  AS stg_sellers,
  (SELECT COUNT(*) FROM olist_mart.dim_sellers)     AS dim_sellers;

-- 6) Order delivered yang tidak punya flag telat (harusnya 8, sama dengan hasil profiling)
SELECT COUNTIF(order_status = 'delivered' AND is_late IS NULL) AS delivered_without_flag
FROM olist_mart.fct_orders;

-- 7) Hitung order yang belum punya review
SELECT COUNTIF(review_score IS NULL) AS orders_without_review
FROM olist_mart.fct_orders;
