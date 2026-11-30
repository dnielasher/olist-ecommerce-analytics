-- 03_delivery_vs_reviews.sql
-- Pertanyaan 2: apakah order telat dapat review lebih rendah, dan seberapa besar bedanya?

-- Cakupan: order delivered yang punya tanggal tiba dan review, 2017-01-01 sampai 2018-08-31
-- Telat = tanggal tiba lebih lambat dari tanggal estimasi (dibandingkan per tanggal, bukan per jam)
-- Hasilnya hanya menunjukkan hubungan, belum tentu sebab-akibat (lihat catatan di bawah)

-- 3a) Tepat waktu vs telat
SELECT
  IF(is_late, 'Late', 'On time or early') AS delivery,
  COUNT(*) AS orders,
  ROUND(AVG(review_score), 2) AS avg_score,
  ROUND(100 * COUNTIF(review_score <= 2) / COUNT(*), 1) AS pct_score_1_2,
  ROUND(100 * COUNTIF(review_score = 5)  / COUNT(*), 1) AS pct_score_5
FROM olist_mart.fct_orders
WHERE order_status = 'delivered'
  AND is_late IS NOT NULL
  AND review_score IS NOT NULL
  AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY delivery
ORDER BY delivery;

-- 3b) Skor review menurut lama telat
SELECT
  CASE
    WHEN delay_days <= 0  THEN '1. On time or early'
    WHEN delay_days <= 3  THEN '2. Late 1-3 days'
    WHEN delay_days <= 7  THEN '3. Late 4-7 days'
    WHEN delay_days <= 14 THEN '4. Late 8-14 days'
    ELSE                       '5. Late 15+ days'
  END AS delay_bucket,
  COUNT(*) AS orders,
  ROUND(AVG(review_score), 2) AS avg_score,
  ROUND(100 * COUNTIF(review_score <= 2) / COUNT(*), 1) AS pct_score_1_2
FROM olist_mart.fct_orders
WHERE order_status = 'delivered'
  AND is_late IS NOT NULL
  AND review_score IS NOT NULL
  AND DATE(purchased_at) BETWEEN '2017-01-01' AND '2018-08-31'
GROUP BY delay_bucket
ORDER BY delay_bucket;

-- Catatan: order yang telat bisa berbeda juga dari sisi wilayah, produk, atau seller, jadi selisih di atas belum tentu karena telatnya saja.
-- Pengecekan awal per state ada di 04_delivery_problem_areas.sql, lanjutannya uji statistik di notebook 01.
