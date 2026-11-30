-- 06_first_order_experience_vs_repeat.sql
-- Pertanyaan 4: apakah pengalaman buruk di order pertama (telat, skor rendah) bikin customer lebih jarang beli lagi?
--
-- Aturan yang dipakai:
--   * Satu orang = satu customer_unique_id. Hanya customer yang order valid pertamanya berstatus delivered dan dibuat mulai 2017-01-01
--   * "Kembali" = ada order valid lain yang dibuat SESUDAH tanggal order pertama tiba, dalam 90 (atau 180) hari.
--     Order yang dibuat sebelum order pertama tiba tidak bisa jadi reaksi atas pengalaman itu, jadi tidak dihitung
--   * Hanya customer yang punya waktu penuh untuk kembali (tanggal tiba minimal 90 / 180 hari sebelum data berakhir, 2018-08-31)
--   * Order valid = status bukan canceled/unavailable dan punya minimal 1 item

-- 6.0) Buat tabel level customer (jalankan ini dulu)
CREATE OR REPLACE TABLE olist_mart.mart_first_order_experience AS
WITH valid_orders AS (
  SELECT
    customer_unique_id,
    order_id,
    order_status,
    DATE(purchased_at) AS order_date,
    DATE(delivered_at) AS delivered_date,
    is_late,
    delay_days,
    review_score,
    customer_state,
    ROW_NUMBER() OVER (PARTITION BY customer_unique_id ORDER BY purchased_at, order_id) AS order_rank
  FROM olist_mart.fct_orders
  WHERE order_status NOT IN ('canceled', 'unavailable')
    AND n_items IS NOT NULL
    AND DATE(purchased_at) <= '2018-08-31'
),
first_orders AS (
  SELECT *
  FROM valid_orders
  WHERE order_rank = 1
    AND order_status = 'delivered'
    AND is_late IS NOT NULL
    AND order_date >= '2017-01-01'
),
next_order AS (
  -- order berikutnya paling awal, yang dibuat setelah order pertama tiba
  SELECT
    f.customer_unique_id,
    MIN(v.order_date) AS next_order_date
  FROM first_orders AS f
  JOIN valid_orders AS v
    ON v.customer_unique_id = f.customer_unique_id
   AND v.order_rank > 1
   AND v.order_date > f.delivered_date
  GROUP BY f.customer_unique_id
)
SELECT
  f.customer_unique_id,
  f.customer_state,
  IF(f.customer_state IN ('SP', 'RJ', 'MG'), f.customer_state, 'Other') AS state_group,
  f.is_late,
  f.delay_days,
  CASE
    WHEN f.delay_days <= 0 THEN '1. On time or early'
    WHEN f.delay_days <= 3 THEN '2. Late 1-3 days'
    ELSE                        '3. Late 4+ days'
  END AS delivery_group,
  f.review_score,
  CASE
    WHEN f.review_score IS NULL THEN 'No review'
    WHEN f.review_score <= 2    THEN '1. Score 1-2'
    WHEN f.review_score = 3     THEN '2. Score 3'
    ELSE                             '3. Score 4-5'
  END AS review_group,
  f.delivered_date,
  DATE_DIFF(n.next_order_date, f.delivered_date, DAY) AS days_to_next_order,
  f.delivered_date <= DATE_SUB(DATE '2018-08-31', INTERVAL 90 DAY)  AS eligible_90d,
  f.delivered_date <= DATE_SUB(DATE '2018-08-31', INTERVAL 180 DAY) AS eligible_180d,
  IFNULL(DATE_DIFF(n.next_order_date, f.delivered_date, DAY) <= 90, FALSE)  AS returned_90d,
  IFNULL(DATE_DIFF(n.next_order_date, f.delivered_date, DAY) <= 180, FALSE) AS returned_180d
FROM first_orders AS f
LEFT JOIN next_order AS n USING (customer_unique_id);

-- 6.0b) Cek cepat: jumlah customer di tabel
SELECT
  COUNT(*) AS customers,
  COUNTIF(eligible_90d) AS eligible_90d,
  COUNTIF(eligible_180d) AS eligible_180d
FROM olist_mart.mart_first_order_experience;

-- 6a) Return rate menurut kondisi pengiriman order pertama
SELECT
  delivery_group,
  COUNTIF(eligible_90d) AS customers_90d,
  COUNTIF(eligible_90d AND returned_90d) AS returned_90d,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(eligible_90d AND returned_90d),
                          COUNTIF(eligible_90d)), 2) AS return_rate_90d_pct,
  COUNTIF(eligible_180d) AS customers_180d,
  COUNTIF(eligible_180d AND returned_180d) AS returned_180d,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(eligible_180d AND returned_180d),
                          COUNTIF(eligible_180d)), 2) AS return_rate_180d_pct
FROM olist_mart.mart_first_order_experience
GROUP BY delivery_group
ORDER BY delivery_group;

-- 6b) Return rate menurut skor review order pertama
SELECT
  review_group,
  COUNTIF(eligible_90d) AS customers_90d,
  COUNTIF(eligible_90d AND returned_90d) AS returned_90d,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(eligible_90d AND returned_90d),
                          COUNTIF(eligible_90d)), 2) AS return_rate_90d_pct,
  COUNTIF(eligible_180d) AS customers_180d,
  COUNTIF(eligible_180d AND returned_180d) AS returned_180d,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(eligible_180d AND returned_180d),
                          COUNTIF(eligible_180d)), 2) AS return_rate_180d_pct
FROM olist_mart.mart_first_order_experience
WHERE review_group != 'No review'
GROUP BY review_group
ORDER BY review_group;

-- 6c) Cek apakah wilayah menjelaskan efek telat: bandingkan telat vs tepat waktu di dalam tiap kelompok state
SELECT
  state_group,
  IF(is_late, 'Late', 'On time or early') AS delivery,
  COUNTIF(eligible_90d) AS customers_90d,
  COUNTIF(eligible_90d AND returned_90d) AS returned_90d,
  ROUND(100 * SAFE_DIVIDE(COUNTIF(eligible_90d AND returned_90d),
                          COUNTIF(eligible_90d)), 2) AS return_rate_90d_pct
FROM olist_mart.mart_first_order_experience
GROUP BY state_group, delivery
ORDER BY state_group, delivery;
