# Data quality notes

Things found while loading and profiling the Olist raw tables, and what I decided to do about each. The order follows the order I ran into them. The queries are in `sql/00_profiling/profiling.sql`.

---

## 0. Loading: `category_translation` got generic column names

Loading `category_translation.csv` with schema auto-detect gave the columns the names `string_field_0` and `string_field_1`. Both columns are text, so BigQuery could not tell the header row from the data. The header had not been loaded as a data row (the first row was already `beleza_saude` and `health_beauty`), but the names were useless. I deleted the table and reloaded it with an explicit schema (`product_category_name:STRING,product_category_name_english:STRING`) and one header row skipped. The table has 71 rows and proper column names.

---

## 1. `customer_id` is not a customer

`customers` has 99,441 rows and 99,441 distinct `customer_id`, but only 96,096 distinct `customer_unique_id`.

`customer_id` is created fresh for every order, while `customer_unique_id` identifies the actual person. The difference of 3,345 is the number of repeat purchases (orders beyond a customer's first). Counting repeat buyers with `customer_id` would show nobody buying twice.

**Decision:** use `customer_unique_id` for anything at the person level (RFM, retention, repeat rate). `customer_id` is only the join key between `orders` and `customers`.

---

## 2. Duplicate and repeated reviews

`order_reviews` has 99,224 rows, 98,410 distinct `review_id` and 98,673 distinct `order_id`. Some `review_id` values appear more than once (814 extra rows), and some orders have more than one review (551 extra rows).

Joining reviews straight onto orders would duplicate order rows and inflate revenue and order counts.

**Decision:** keep one review per order, the one with the latest `review_answer_timestamp`. `stg_order_reviews` has one row per order (98,673 rows).

Side effect: 99,441 orders against 98,673 reviewed orders means 768 orders have no review. Their `review_score` is `NULL` in the mart and averages ignore them.

---

## 3. Order statuses and the usable time window

| Status | Orders |
|---|---|
| delivered | 96,478 |
| shipped | 1,107 |
| canceled | 625 |
| unavailable | 609 |
| invoiced | 314 |
| processing | 301 |
| created | 5 |
| approved | 2 |

About 97% of orders are `delivered`. Delivery and review analysis uses delivered orders only.

Orders run from September 2016 to October 2018, but the volume is very uneven. 2016 has only 329 orders (September 4, October 324, December 1, nothing in November). September and October 2018 have 16 and 4 orders. From January 2017 (800 orders) to August 2018 (6,512) every month has a meaningful volume.

**Decision:** trend analysis covers January 2017 to August 2018, so incomplete months do not look like a collapse or a launch. A valid order is one that is not `canceled` or `unavailable` and has at least one item; revenue is the sum of item prices on valid orders, without freight.

---

## 4. Delivered orders with no delivery date

8 orders have status `delivered` but an empty `order_delivered_customer_date`.

**Decision:** leave them in the data. Their `delivery_days`, `delay_days` and `is_late` are `NULL` in the mart, so they drop out of every delivery-time calculation on their own.

---

## 5. Zip code prefixes

Zip code prefixes are five-digit codes. A column like this loses its leading zeros when it is read as a number (`01037` becomes `1037`).

**Decision:** staging pads every prefix back to five characters with `LPAD` and stores it as a string. The staging test for prefixes that are not five characters long returns 0.

---

## 6. Product categories: nulls and missing translations

610 products have no category. Two categories in `products` have no match in `category_translation`: `portateis_cozinha_e_preparadores_de_alimentos` and `pc_gamer`.

**Decision:** use the English name where there is one, fall back to the Portuguese name, and use `unknown` for nulls (`COALESCE` in `stg_products`). The misspelled source columns `product_name_lenght` and `product_description_lenght` are renamed.

---

## 7. Payments: one order, several rows

2,961 orders have more than one payment row. Payment types by row count:

| Type | Rows |
|---|---|
| credit_card | 76,795 |
| boleto | 19,784 |
| voucher | 5,775 |
| debit_card | 1,529 |
| not_defined | 3 |

The 3 `not_defined` rows all have a payment value of 0.

**Decision:** aggregate payments to one row per order before joining, so the same order's value is not counted twice. The `not_defined` rows are harmless for totals and are excluded when comparing payment types.

---

## 8. Geolocation has many rows per zip code

`geolocation` has 1,000,163 rows but only 19,015 distinct zip code prefixes, so each prefix appears about 50 times. Some coordinates fall outside Brazil.

**Decision:** keep only coordinates inside Brazil's rough bounding box and average latitude and longitude per prefix to get one row each.

---

## 9. A review can be written before the order arrives

Olist's dataset description says the satisfaction survey is sent when the customer receives the order or when the estimated delivery date has passed. In the data, 4,749 of the 6,378 late orders with a review (74.5%) have a review created before the delivery date, against 221 of 89,182 on-time orders (0.25%). Those early reviews score 1.84 on average, against 3.53 for late orders reviewed on or after delivery.

**Decision:** report the delivery-versus-rating comparison twice, on all orders and on reviews written on or after the delivery date only. The headline gap of 2.02 points shrinks to 0.77 in the second comparison. See `sql/03_analysis/05_review_timing_check.sql` and notebook 01.

---

## 10. Pipeline issue: partitioned fact tables came out empty

The first versions of `fct_orders` and `fct_order_items` were created with `PARTITION BY DATE(purchased_at)` and contained 0 rows, while `dim_customers` was correct. The likely cause is that partitions in the BigQuery sandbox expire after 60 days, and this data is from 2016-2018, so every partition expired as soon as the table was created. That explanation is supported by the fix: without partitioning, the row counts came back in full. Replacing the tables with `CREATE OR REPLACE` also failed with "Cannot replace a table with a different partitioning spec", so both tables were dropped and rebuilt without partitioning (clustering kept).

---

## Tests

- **Staging** (`sql/01_staging/99_tests.sql`): primary keys unique, no orders without a customer, no items without a product, all zip code prefixes five characters. All returned 0. Row counts match the raw layer, with 98,673 in `stg_order_reviews`.
- **Mart** (`sql/02_mart/99_tests.sql`): 99,441 orders in `fct_orders` with no duplicates, 112,650 items in `fct_order_items`, item prices summing to 13,591,643.7 in staging and both fact tables, 96,096 customers in `dim_customers`, 8 delivered orders without a delay flag (the same 8 found while profiling) and 768 orders without a review.
