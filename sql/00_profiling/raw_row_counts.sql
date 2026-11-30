-- Pastikan tidak ada baris hilang
SELECT 'orders' AS tbl, COUNT(*) AS n FROM olist_raw.orders UNION ALL
SELECT 'customers', COUNT(*) FROM olist_raw.customers UNION ALL
SELECT 'order_items', COUNT(*) FROM olist_raw.order_items UNION ALL
SELECT 'order_payments', COUNT(*) FROM olist_raw.order_payments UNION ALL
SELECT 'order_reviews', COUNT(*) FROM olist_raw.order_reviews UNION ALL
SELECT 'products', COUNT(*) FROM olist_raw.products UNION ALL
SELECT 'sellers', COUNT(*) FROM olist_raw.sellers UNION ALL
SELECT 'geolocation', COUNT(*) FROM olist_raw.geolocation UNION ALL
SELECT 'category_translation', COUNT(*) FROM olist_raw.category_translation;
