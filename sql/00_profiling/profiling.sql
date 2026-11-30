-- 1a. Cek distribusi status order dan rentang waktu
SELECT 
  order_status, 
  COUNT(*) AS n,
  MIN(order_purchase_timestamp) AS first_order,
  MAX(order_purchase_timestamp) AS last_order
FROM olist_raw.orders
GROUP BY 1
ORDER BY n DESC;
      
-- 1b. Cek jumlah order per bulan
SELECT 
  FORMAT_TIMESTAMP('%Y-%m', SAFE_CAST(order_purchase_timestamp AS TIMESTAMP)) AS ym,
  COUNT(*) AS n_orders
FROM olist_raw.orders 
GROUP BY 1 
ORDER BY 1;

-- 2. Bandingkan customer_id dengan customer_unique_id
SELECT 
  COUNT(*),
  COUNT(DISTINCT customer_id) AS n_customer_id,
  COUNT(DISTINCT customer_unique_id) AS n_unique_customers
FROM olist_raw.customers;

-- 3. Duplikasi di order_reviews
SELECT
  COUNT(*) AS n_rows,
  COUNT(DISTINCT review_id) AS n_review_id,
  COUNT(DISTINCT order_id) AS n_order_id
FROM olist_raw.order_reviews;

-- 4. Kategori produk kosong dan terjemahan yang tidak lengkap
SELECT COUNTIF(product_category_name IS NULL) AS null_category
FROM olist_raw.products;

SELECT DISTINCT p.product_category_name
FROM olist_raw.products p
LEFT JOIN olist_raw.category_translation t USING (product_category_name)
WHERE t.product_category_name IS NULL AND p.product_category_name IS NOT NULL;

-- 5. Pembayaran: satu order bisa punya banyak baris
SELECT 
  payment_type, 
  COUNT(*) AS n, 
  ROUND(SUM(payment_value), 0) AS total
FROM olist_raw.order_payments GROUP BY 1 ORDER BY n DESC;

SELECT COUNT(*) AS orders_with_multi_payment
FROM (SELECT order_id FROM olist_raw.order_payments GROUP BY 1 HAVING COUNT(*) > 1);

-- 6. Order delivered yang tidak punya tanggal tiba
SELECT 
  COUNT(*) AS delivered_but_no_date
FROM olist_raw.orders
WHERE order_status = 'delivered' AND order_delivered_customer_date IS NULL;

-- 7. Geolocation: banyak baris per zip code
SELECT 
  COUNT(*) AS n_rows,
  COUNT(DISTINCT geolocation_zip_code_prefix) AS n_zip
FROM olist_raw.geolocation;
