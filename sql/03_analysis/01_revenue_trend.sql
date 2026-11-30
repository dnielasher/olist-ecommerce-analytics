-- 01_revenue_trend.sql
-- Pertanyaan 1: bagaimana tren revenue dan kapan puncaknya?
--
-- Definisi (sama di semua query analisis):
--   valid order : status bukan canceled/unavailable dan punya minimal 1 item
--   revenue     : jumlah price item di order valid, freight dipisah
--   periode     : 2017-01-01 sampai 2018-08-31 (di luar itu jumlah order terlalu sedikit)

-- 1a) Tren bulanan: revenue, pertumbuhan MoM, dan total kumulatif
WITH monthly AS (
  SELECT
    DATE_TRUNC(DATE(purchased_at), MONTH) AS month,
    COUNT(*) AS orders,
    SUM(items_value) AS revenue,
    SUM(freight_value) AS freight
  FROM olist_mart.fct_orders
  WHERE order_status NOT IN ('canceled', 'unavailable')
    AND n_items IS NOT NULL
    AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
  GROUP BY month
)
SELECT
  month,
  orders,
  ROUND(revenue, 0) AS revenue,
  ROUND(SAFE_DIVIDE(revenue, orders), 2) AS avg_order_value,
  ROUND(100 * SAFE_DIVIDE(
    revenue - LAG(revenue) OVER (ORDER BY month),
    LAG(revenue) OVER (ORDER BY month)), 1) AS revenue_mom_pct,
  ROUND(SUM(revenue) OVER (ORDER BY month), 0)    AS cumulative_revenue
FROM monthly
ORDER BY month;

-- 1b) Hari apa saja yang bikin puncak November 2017
SELECT
  DATE(purchased_at) AS day,
  COUNT(*) AS orders,
  ROUND(SUM(items_value), 0) AS revenue
FROM olist_mart.fct_orders
WHERE order_status NOT IN ('canceled', 'unavailable')
  AND n_items IS NOT NULL
  AND DATE(purchased_at) BETWEEN '2017-11-01' AND '2017-11-30'
GROUP BY day
ORDER BY orders DESC
LIMIT 5;
