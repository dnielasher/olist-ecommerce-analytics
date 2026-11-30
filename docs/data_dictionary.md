# Data dictionary

Tables built in BigQuery. Types are those used in BigQuery. Raw tables (`olist_raw`) are the CSV files exactly as loaded and are described in the Kaggle dataset documentation.

## Staging layer (`olist_staging`)

One cleaned table per raw table. Names are made readable, types are set, duplicates are removed where noted.

| Table | Grain | Columns |
|---|---|---|
| `stg_orders` | one row per order | `order_id`, `customer_id`, `order_status`, `purchased_at`, `approved_at`, `shipped_at`, `delivered_at`, `estimated_delivery_at` (all `_at` columns are TIMESTAMP) |
| `stg_customers` | one row per `customer_id` | `customer_id`, `customer_unique_id`, `zip_code_prefix` (5-character STRING), `city`, `state` |
| `stg_sellers` | one row per seller | `seller_id`, `zip_code_prefix`, `city`, `state` |
| `stg_order_items` | one row per order item | `order_id`, `order_item_id`, `product_id`, `seller_id`, `shipping_limit_at`, `price` (NUMERIC), `freight_value` (NUMERIC) |
| `stg_order_payments` | one row per payment | `order_id`, `payment_sequential`, `payment_type`, `payment_installments`, `payment_value` (NUMERIC) |
| `stg_order_reviews` | one row per order (latest review kept) | `review_id`, `order_id`, `review_score` (1-5), `review_comment_title`, `review_comment_message`, `review_created_at`, `review_answered_at` |
| `stg_products` | one row per product | `product_id`, `category` (English; `unknown` if missing), `name_length`, `description_length`, `photos_qty`, `weight_g`, `length_cm`, `height_cm`, `width_cm` |
| `stg_geolocation` | one row per zip code prefix | `zip_code_prefix`, `lat`, `lng` |

## Dimension tables (`olist_mart`)

| Table | Grain | Columns |
|---|---|---|
| `dim_customers` | one row per person (`customer_unique_id`) | `customer_unique_id`, `city`, `state`, `zip_code_prefix` (location of the most recent order) |
| `dim_products` | one row per product | `product_id`, `category`, `name_length`, `description_length`, `photos_qty`, `weight_g`, `length_cm`, `height_cm`, `width_cm` |
| `dim_sellers` | one row per seller | `seller_id`, `city`, `state`, `zip_code_prefix` |

## `fct_orders` (one row per order)

| Column | Type | Description |
|---|---|---|
| `order_id` | STRING | Order identifier |
| `customer_unique_id` | STRING | The person who placed the order |
| `customer_state`, `customer_city` | STRING | Location on the order |
| `order_status` | STRING | delivered, shipped, canceled, unavailable, invoiced, processing, created, approved |
| `purchased_at`, `approved_at`, `shipped_at`, `delivered_at`, `estimated_delivery_at` | TIMESTAMP | Order milestones |
| `n_items`, `n_sellers` | INT64 | Items on the order and distinct sellers; `NULL` for orders without items |
| `items_value` | NUMERIC | Sum of item prices (no freight); `NULL` for orders without items |
| `freight_value` | NUMERIC | Sum of freight |
| `gmv` | NUMERIC | `items_value + freight_value` |
| `payment_value`, `max_installments`, `main_payment_type` | NUMERIC, INT64, STRING | Payments aggregated to the order; main type is the one with the largest value |
| `review_score` | INT64 | Score of the order's (latest) review; `NULL` if there is none |
| `delivery_days` | INT64 | Whole days from purchase to delivery; `NULL` if not delivered |
| `delay_days` | INT64 | Delivery date minus estimated date, in days; positive means late |
| `is_late` | BOOL | Delivered on a later *date* than the estimate; `NULL` if not delivered |

## `fct_order_items` (one row per order item)

`order_id`, `order_item_id`, `product_id`, `seller_id`, `customer_unique_id`, `customer_state`, `order_status`, `purchased_at`, `category`, `seller_state`, `price`, `freight_value`, `item_gmv` (`price + freight_value`).

## Tables written by the notebooks and by SQL 06 (`olist_mart`)

| Table | Grain | Columns |
|---|---|---|
| `mart_rfm` | one row per customer | `customer_unique_id`, `last_purchase`, `recency_days` (to 2018-09-01), `frequency` (orders), `monetary` (sum of item prices), `r_score` and `m_score` (1-5, 5 best), `segment` |
| `mart_cohort_retention` | one row per cohort and month | `cohort_month`, `months_since_first`, `retention_pct` (percentage of the cohort ordering in that month), `cohort_customers` |
| `mart_first_order_experience` | one row per customer whose first valid order was delivered | `customer_unique_id`, `customer_state`, `state_group`, `is_late`, `delay_days`, `delivery_group`, `review_score`, `review_group`, `delivered_date`, `days_to_next_order`, `eligible_90d`, `eligible_180d`, `returned_90d`, `returned_180d` |

RFM segments: **Repeat customers** (2+ orders); for one-order customers, **Recent big spenders**, **Recent customers**, **Lapsed big spenders**, **Lapsed customers** and **Middle**, from the recency and monetary scores.

## Dashboard tables (`olist_mart`)

Definitions are applied in SQL: a valid order is one not `canceled`/`unavailable` with at least one item; `revenue` is zero on other orders; delivery and review columns are `NULL` unless the order is delivered with a delivery date. Period: 2017-01-01 to 2018-08-31.

| Table | Grain | Columns |
|---|---|---|
| `dash_orders` | one row per order | `order_id`, `customer_unique_id`, `customer_state`, `order_status`, `order_date`, `order_month`, `valid_order_flag`, `revenue`, `freight`, `delivered_flag`, `late_flag`, `delay_days`, `delivery_days`, `delay_bucket`, `review_score_delivered`, `low_score_flag` (score 1-2), `review_timing` (before or on/after delivery date) |
| `dash_order_items` | one row per valid order item | `order_id`, `order_item_id`, `seller_id`, `seller_state`, `customer_state`, `category`, `order_date`, `order_month`, `revenue`, `freight` |
| `dash_seller_performance` | one row per seller with 30+ delivered orders | `seller_id`, `seller_label`, `seller_state`, `delivered_orders`, `late_orders`, `late_pct`, `avg_review_score`, `revenue` |
| `dash_return_rates` | one row per group and window | `dimension`, `group_name`, `window_days`, `customers`, `returned`, `return_rate_pct`, `ci_low_pct`, `ci_high_pct` (95% Wilson interval) |
