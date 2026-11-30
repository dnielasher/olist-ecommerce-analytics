-- 05_review_timing_check.sql
-- Pengecekan tambahan untuk analisis telat vs review.
--
-- Menurut deskripsi dataset Olist, survei dikirim saat barang diterima ATAU saat tanggal estimasi sudah lewat.
-- Jadi order telat bisa sudah direview sebelum barangnya tiba, dan skor rendahnya bisa berarti "barang belum sampai", bukan akibat telatnya sendiri.
-- Query ini membagi order berdasar apakah review dibuat sebelum tanggal tiba, lalu membandingkan skor di tiap kelompok.
--
-- Cakupan: order delivered yang punya tanggal tiba dan review, 2017-01-01 sampai 2018-08-31
-- Waktu review dibandingkan per tanggal karena review_created_at tidak punya jam yang berarti

SELECT
  IF(o.is_late, 'Late', 'On time or early') AS delivery,
  CASE
    WHEN DATE(r.review_created_at) < DATE(o.delivered_at) THEN 'Reviewed before delivery date'
    ELSE 'Reviewed on or after delivery date'
  END AS review_timing,
  COUNT(*) AS orders,
  ROUND(AVG(r.review_score), 2) AS avg_score,
  ROUND(100 * COUNTIF(r.review_score <= 2) / COUNT(*), 1) AS pct_score_1_2
FROM olist_mart.fct_orders AS o
JOIN olist_staging.stg_order_reviews AS r USING (order_id)
WHERE o.order_status = 'delivered'
  AND o.is_late IS NOT NULL
  AND DATE(o.purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY delivery, review_timing
ORDER BY delivery, review_timing;
