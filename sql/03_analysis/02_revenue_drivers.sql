-- 02_revenue_drivers.sql
-- Lanjutan pertanyaan 1: revenue paling banyak datang dari kategori, wilayah, atau seller mana?

-- 2a) 15 kategori teratas, dengan porsi revenue dan porsi kumulatif (Pareto)
WITH cat AS (
  SELECT
    category,
    COUNT(DISTINCT order_id) AS orders,
    SUM(price) AS revenue
  FROM olist_mart.fct_order_items
  WHERE order_status NOT IN ('canceled', 'unavailable')
    AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
  GROUP BY category
)
SELECT
  category,
  orders,
  ROUND(revenue, 0) AS revenue,
  ROUND(100 * revenue / SUM(revenue) OVER (), 1) AS share_pct,
  ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1) AS cumulative_share_pct
FROM cat
ORDER BY revenue DESC
LIMIT 15;

-- 2b) Revenue per state customer, plus ongkir sebagai persen dari revenue
SELECT
  customer_state,
  COUNT(*) AS orders,
  ROUND(SUM(items_value), 0) AS revenue,
  ROUND(100 * SUM(items_value) / SUM(SUM(items_value)) OVER (), 1) AS share_pct,
  ROUND(SAFE_DIVIDE(SUM(items_value), COUNT(*)), 2) AS avg_order_value,
  ROUND(100 * SAFE_DIVIDE(SUM(freight_value), SUM(items_value)), 1) AS freight_pct_of_revenue
FROM olist_mart.fct_orders
WHERE order_status NOT IN ('canceled', 'unavailable')
  AND n_items IS NOT NULL
  AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY customer_state
ORDER BY revenue DESC;

-- 2c) Konsentrasi seller: bagi seller jadi 10 kelompok sama besar berdasar revenue
WITH seller_rev AS (
  SELECT seller_id, SUM(price) AS revenue
  FROM olist_mart.fct_order_items
  WHERE order_status NOT IN ('canceled', 'unavailable')
    AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
  GROUP BY seller_id
),
ranked AS (
  SELECT seller_id, revenue, NTILE(10) OVER (ORDER BY revenue DESC) AS decile
  FROM seller_rev
)
SELECT
  decile,
  COUNT(*) AS sellers,
  ROUND(SUM(revenue), 0) AS revenue,
  ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS share_pct
FROM ranked
GROUP BY decile
ORDER BY decile;
