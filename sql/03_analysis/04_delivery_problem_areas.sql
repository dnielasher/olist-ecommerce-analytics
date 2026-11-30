-- 04_delivery_problem_areas.sql
-- Pertanyaan 3: wilayah dan seller mana yang pengirimannya paling bermasalah?
-- Cakupan: order delivered yang punya tanggal tiba, 2017-01-01 sampai 2018-08-31

-- 4a) Per state customer (minimal 500 order delivered)
-- Skor review order telat vs tepat waktu ikut ditampilkan per state, untuk cek apakah selisih di 03 tetap ada di tiap wilayah
SELECT
  customer_state,
  COUNT(*) AS delivered_orders,
  ROUND(100 * COUNTIF(is_late) / COUNT(*), 1) AS late_pct,
  ROUND(AVG(delivery_days), 1) AS avg_delivery_days,
  ROUND(AVG(IF(is_late, review_score, NULL)), 2) AS avg_score_late,
  ROUND(AVG(IF(NOT is_late, review_score, NULL)), 2) AS avg_score_on_time
FROM olist_mart.fct_orders
WHERE order_status = 'delivered'
  AND is_late IS NOT NULL
  AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY late_pct DESC;

-- 4b) Seller dengan persentase telat tertinggi (minimal 50 order delivered)
--     Dihitung per pasangan seller dan order dulu, supaya order dengan beberapa item dari seller yang sama dihitung sekali.
--     Kalau satu order berisi item dari beberapa seller, telatnya dihitung ke masing-masing seller.
WITH seller_orders AS (
  SELECT
    seller_id,
    order_id,
    ANY_VALUE(seller_state) AS seller_state,
    SUM(price) AS revenue
  FROM olist_mart.fct_order_items
  GROUP BY seller_id, order_id
)
SELECT
  s.seller_id,
  s.seller_state,
  COUNT(*) AS orders,
  ROUND(100 * COUNTIF(o.is_late) / COUNT(*), 1) AS late_pct,
  ROUND(AVG(o.review_score), 2) AS avg_score,
  ROUND(SUM(s.revenue), 0) AS revenue
FROM seller_orders AS s
JOIN olist_mart.fct_orders AS o USING (order_id)
WHERE o.order_status = 'delivered'
  AND o.is_late IS NOT NULL
  AND DATE(o.purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY s.seller_id, s.seller_state
HAVING COUNT(*) >= 50
ORDER BY late_pct DESC
LIMIT 15;

-- 4c) Persentase telat dan rata-rata skor review per bulan
--     Cek apakah keterlambatan menumpuk di bulan ramai, misalnya Black Friday
SELECT
  DATE_TRUNC(DATE(purchased_at), MONTH)       AS month,
  COUNT(*)                                    AS delivered_orders,
  ROUND(100 * COUNTIF(is_late) / COUNT(*), 1) AS late_pct,
  ROUND(AVG(review_score), 2)                 AS avg_score
FROM olist_mart.fct_orders
WHERE order_status = 'delivered'
  AND is_late IS NOT NULL
  AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY month
ORDER BY month;
