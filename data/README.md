# Data

The raw CSV files are not included in this repository.

Download the **Brazilian E-Commerce Public Dataset by Olist** from Kaggle
(https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and check the licence terms on that page.
It contains nine files:

| File | Loaded into BigQuery as |
|---|---|
| olist_orders_dataset.csv | `olist_raw.orders` |
| olist_customers_dataset.csv | `olist_raw.customers` |
| olist_order_items_dataset.csv | `olist_raw.order_items` |
| olist_order_payments_dataset.csv | `olist_raw.order_payments` |
| olist_order_reviews_dataset.csv | `olist_raw.order_reviews` |
| olist_products_dataset.csv | `olist_raw.products` |
| olist_sellers_dataset.csv | `olist_raw.sellers` |
| olist_geolocation_dataset.csv | `olist_raw.geolocation` |
| product_category_name_translation.csv | `olist_raw.category_translation` |

Loading notes are in the main README, under "Reproducing this".
