-- 1) Primary key harus unik (hasil: 0 semua)
SELECT 'orders' AS tbl, COUNT(*) - COUNT(DISTINCT order_id) AS dup FROM olist_staging.stg_orders UNION ALL
SELECT 'customers', COUNT(*) - COUNT(DISTINCT customer_id) FROM olist_staging.stg_customers UNION ALL
SELECT 'reviews', COUNT(*) - COUNT(DISTINCT order_id) FROM olist_staging.stg_order_reviews UNION ALL
SELECT 'products', COUNT(*) - COUNT(DISTINCT product_id) FROM olist_staging.stg_products UNION ALL
SELECT 'order_items', COUNT(*) - COUNT(DISTINCT CONCAT(order_id, '-', order_item_id)) FROM olist_staging.stg_order_items;

-- 2) Integritas referensi: order tanpa customer, item tanpa produk (hasil: 0)
SELECT COUNT(*) AS orphan_orders
FROM olist_staging.stg_orders o
LEFT JOIN olist_staging.stg_customers c USING (customer_id)
WHERE c.customer_id IS NULL;

SELECT COUNT(*) AS orphan_items
FROM olist_staging.stg_order_items i
LEFT JOIN olist_staging.stg_products p USING (product_id)
WHERE p.product_id IS NULL;

-- 3) Zip code harus 5 digit (hasil: 0)
SELECT COUNT(*) AS bad_zip
FROM olist_staging.stg_customers
WHERE LENGTH(zip_code_prefix) != 5;


SELECT 'stg_orders' AS tbl, COUNT(*) AS n FROM olist_staging.stg_orders UNION ALL
SELECT 'stg_customers', COUNT(*) FROM olist_staging.stg_customers UNION ALL
SELECT 'stg_order_items', COUNT(*) FROM olist_staging.stg_order_items UNION ALL
SELECT 'stg_order_payments', COUNT(*) FROM olist_staging.stg_order_payments UNION ALL
SELECT 'stg_order_reviews', COUNT(*) FROM olist_staging.stg_order_reviews UNION ALL
SELECT 'stg_products', COUNT(*) FROM olist_staging.stg_products UNION ALL
SELECT 'stg_sellers', COUNT(*) FROM olist_staging.stg_sellers UNION ALL
SELECT 'stg_geolocation', COUNT(*) FROM olist_staging.stg_geolocation;
