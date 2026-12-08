# Olist E-Commerce Analytics

An end-to-end analysis of a Brazilian online marketplace, built with BigQuery, Python (Google Colab) and Looker Studio. The question behind most of the work: **where does the marketplace lose customer satisfaction, and what does that cost it in repeat business?**

**Live dashboard:** https://datastudio.google.com/reporting/2a149143-78e5-4509-819d-50a034a80116

![Executive overview](docs/images/dashboard_page1.png)

## What this project covers

I wanted one project that covers the whole workflow instead of a single skill: loading messy relational data into a warehouse, cleaning and modelling it with SQL, testing hypotheses in Python, and presenting the result to people who do not read SQL. The Olist dataset suits this because it is real, spread over nine tables, and not clean. I worked as if I were an analyst supporting the marketplace's management team.

The analysis covers January 2017 to August 2018, which is about 98,000 valid orders and 95,000 customers.

## Key findings

**Revenue.** R$13.45 million from 97,905 valid orders. Revenue grew quickly through 2017 (R$120k in January to R$660k in October) and then flattened at roughly R$0.85-1.0 million a month in 2018. The growth came from more orders, not bigger baskets: the average order value stayed between R$125 and R$153. November 2017 was the peak, and a single day (24 November, Black Friday) brought about 15% of that month's orders.

**Concentration.** SP, RJ and MG account for 63% of revenue, the top five product categories for 40%, and the top 10% of sellers for 67%.

**Delivery and reviews.** About 7% of delivered orders arrived after the estimated date. Late orders score 2.27 on average against 4.29 for on-time orders, a large effect (Cliff's delta -0.64). But about 75% of late orders were reviewed *before* they arrived, which fits the dataset description that the survey goes out when the order is received or the estimated date has passed. Looking only at reviews written on or after the delivery date, the gap shrinks to 0.77 points (95% CI 0.70 to 0.84), and it stays at 0.75 after controlling for state, month, order value, freight and number of items.

**Lateness comes in episodes.** November 2017 (12.4%), February 2018 (14.1%) and March 2018 (19.0%) stand out against 1-8% in most other months. The February-March spike came without a jump in order volume. By state, RJ (12.1%) is about 2.7 times SP (4.5%), and several Northeast states are higher still, though some rest on fewer than 500 orders.

**Customers rarely come back.** 97% of customers order once. 3.0% order more than once, and 30% of those placed their second order on the same day as the first, so only about 2% of customers return on a later day. On average 0.48% of a cohort orders again in month 1 and about 0.2% a month from month 5 on.

**Customer value is the first basket.** Two segments of one-time big spenders (top 40% of spend) are 30% of customers and 58% of revenue. Repeat customers are 3% of customers and 5.6% of revenue.

**A bad first delivery costs a little repeat business.** Customers whose first order arrived 4 or more days late ordered again within 90 days of delivery at 0.73%, against 1.15% for on-time orders (relative risk 0.63, 95% CI 0.44 to 0.92). The absolute effect is small: about 20 more of the 5,258 late customers would have come back at the on-time rate. The main cost of late delivery in this data shows up in review scores, not in lost repeat purchases.

## Recommendations

These follow from the findings above; the ones marked as hypotheses were not tested in this data.

1. **Cut long delays and manage expectations around them.** Orders 4 or more days late are 4.7% of deliveries and score 1.7 to 2.1. Because most late orders are reviewed before they arrive, proactive messages when an order will miss its estimate, and more realistic estimates, are worth testing (hypothesis).
2. **Focus logistics on RJ and the Northeast.** RJ is the second-largest market and has a late rate of 12.1%.
3. **Run a seller watch list** based on late rate and review score, and treat sellers with late deliveries but good ratings differently from those with both problems.
4. **Manage seller concentration.** About 300 sellers produce two thirds of revenue.
5. **Report ratings written before and after delivery separately**, especially when judging sellers, and consider testing a later survey trigger (hypothesis).
6. **Monitor the monthly late rate with an alert threshold.** The February-March 2018 spike had no matching volume spike, so watching capacity alone would not have caught it.
7. **Treat retention as an experiment, not a main revenue lever.** One extra percentage point of customers ordering again is worth roughly R$130k, about 1% of revenue in this period, assuming a second order of average size. A win-back test on lapsed big spenders (13,908 customers, 28.7% of revenue) with a control group is a reasonable start (hypothesis).

## How it works

```mermaid
flowchart LR
  A[Kaggle CSVs<br/>9 tables] --> B[(olist_raw)]
  B --> C[(olist_staging<br/>typed, cleaned, deduplicated)]
  C --> D[(olist_mart<br/>fact and dimension tables)]
  D --> E[SQL analysis]
  D --> F[Colab notebooks<br/>tests, RFM, cohorts, repeat purchase]
  F -->|mart_rfm, mart_cohort_retention| D
  D --> G[dash_* tables]
  G --> H[Looker Studio dashboard]
```

- **`olist_raw`** holds the CSVs exactly as loaded.
- **`olist_staging`** has one cleaned table per raw table: readable names, proper types, duplicates removed, zip codes padded.
- **`olist_mart`** holds the fact and dimension tables (`fct_orders`, `fct_order_items`, `dim_*`) and the tables written back by the notebooks.
- **`dash_*`** tables are small, dashboard-ready tables with the definitions already applied, so the dashboard needs no filters of its own.

Every layer has tests: unique keys, no orphan rows, row counts that match between layers, and item prices that reconcile between staging and the marts.

### Notebooks

| Notebook | Question | Methods |
|---|---|---|
| `01_delivery_vs_rating` | Does late delivery lower review scores, and by how much? | Mann-Whitney test, Cliff's delta, bootstrap CI, review-timing split, OLS with controls |
| `02_customer_segmentation_retention` | Who are the valuable customers, and who comes back? | Rule-based RFM, second-order rates, cohort retention heatmap |
| `03_first_order_experience_vs_repeat` | Does a bad first experience reduce repeat purchases? | Two-proportion tests with Newcombe and Wilson intervals, Cochran-Armitage trend test, Mantel-Haenszel odds ratio |

## Data and definitions

- **Data:** [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) on Kaggle, nine CSV files. Raw files are not in this repository; see [`data/README.md`](data/README.md). The dataset is shared under a CC BY-NC-SA 4.0 licence (confirm on its Kaggle page); this repository is non-commercial and does not redistribute the data.
- **Valid order:** status not `canceled` or `unavailable`, with at least one item.
- **Revenue:** item prices on valid orders, excluding freight.
- **Period:** January 2017 to August 2018. 2016 has only 329 orders and September-October 2018 only 20.
- **Late:** delivered on a later *date* than the estimated delivery date (the estimate is always midnight, so comparing timestamps would flag deliveries made on the estimated day).
- **Customer:** `customer_unique_id`. The `customer_id` column changes with every order.

More detail, including the statistical methods, is in [`docs/methodology.md`](docs/methodology.md) and [`docs/data_dictionary.md`](docs/data_dictionary.md).

## Data quality

The full log, with the evidence and the decision for each issue, is in [`docs/data_quality_log.md`](docs/data_quality_log.md). The ones that matter most for the results:

- `customer_id` is generated per order, so customer-level analysis has to use `customer_unique_id`. Using the wrong one would make every customer look like a one-time buyer.
- Some orders have several reviews and some review IDs repeat. I keep one review per order (the latest) so joins cannot duplicate orders.
- A review can be written before the order arrives. This changes how the delivery-versus-rating result should be read (see key findings).
- Fact tables first came out empty because I had partitioned them, and BigQuery sandbox partitions expire after 60 days while this data is from 2016-2018. I dropped the partitioning and kept clustering.

## Reproducing this

1. Download the dataset (see [`data/README.md`](data/README.md)).
2. In BigQuery, create `olist_raw`, `olist_staging` and `olist_mart` in the same location.
3. Load each CSV into `olist_raw` using the table names in `data/README.md`. Use header rows to skip = 1. For `order_reviews`, enable "quoted newlines", because review comments contain line breaks. For `category_translation`, turn off schema auto-detect and supply the schema `product_category_name:STRING,product_category_name_english:STRING`; auto-detect cannot tell the header row from the data in a table with two text columns.
4. Run the SQL in this order, one statement at a time where a file holds several:

| Step | Files | Notes |
|---|---|---|
| Checks | `sql/00_profiling/` | Optional; the findings are in the data quality log |
| Staging | `sql/01_staging/stg_*.sql`, then `99_tests.sql` | The eight staging files are independent of each other |
| Mart | `dim_*.sql`, `fct_orders.sql`, then `fct_order_items.sql`, then `99_tests.sql` | `fct_order_items` reads from `fct_orders` |
| Analysis | `sql/03_analysis/01` to `05` | Independent of each other |
| First-order table | `06_first_order_experience_vs_repeat.sql` | Run statement 6.0 first; it creates `mart_first_order_experience` |
| Notebooks | `notebooks/01`, `02`, `03` in Google Colab | Set your own project ID in the first cell. Notebook 2 writes `mart_rfm` and `mart_cohort_retention` |
| Dashboard tables | `sql/04_dashboard/dashboard_tables.sql` | Needs everything above |

5. Connect Looker Studio to the `dash_*` tables, `mart_rfm` and `mart_cohort_retention`. The published dashboard uses Looker Studio extracts (static copies) of these tables.

If you use the BigQuery sandbox, tables expire after 60 days; re-run the steps above to rebuild them.

## Repository layout

```
data/               how to get the data (no raw files)
docs/               data dictionary, data quality log, methodology, dashboard screenshots
notebooks/          Colab notebooks
sql/
  00_profiling/     checks on the raw layer
  01_staging/       one cleaning query per raw table, plus tests
  02_mart/          fact and dimension tables, plus tests
  03_analysis/      queries behind each business question
  04_dashboard/     dashboard-ready tables
```

## Language

The README, documentation and dashboard are in English. Code comments and the text inside the notebooks are in Indonesian. Numbers follow English formatting everywhere (4,749 is four thousand seven hundred forty-nine; 2.27 is two point two seven).

## Limitations

- Observational data from 2016-2018. The results are associations, not proof of cause, and the patterns may not hold today.
- No cost or margin data, so everything is revenue, not profit.
- Very few customers order more than once, so repeat-purchase estimates rest on small numbers. Several comparisons were run, so p-values around 0.01-0.05 should be read as suggestive.
- A late order can differ from an on-time one in ways the data does not capture, such as damaged items or seller communication. Customers who review after delivery are a self-selected minority of late orders.
- Seller-level rates are based on 30 to a few hundred orders per seller and are noisy.

## Tools

BigQuery (SQL: CTEs, window functions, `QUALIFY`), Python in Google Colab (pandas, SciPy, statsmodels, matplotlib, seaborn), Looker Studio.

## About me

I'm Daniel Asher Pribadi, working towards a data analyst role. This project is part of my portfolio.

https://www.linkedin.com/in/danielasher11

Data: Olist, via Kaggle.
