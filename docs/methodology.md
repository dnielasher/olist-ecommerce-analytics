# Methodology

## Definitions used throughout

| Term | Definition |
|---|---|
| Valid order | `order_status` not `canceled` or `unavailable`, and at least one item |
| Revenue | Sum of item prices on valid orders. Freight is reported separately |
| Period | 2017-01-01 to 2018-08-31 |
| Delivered order | Status `delivered` with a delivery date. All delivery and review metrics use these |
| Late | Delivered on a later date than the estimated delivery date. Dates are compared, not timestamps, because the estimate is always at 00:00:00 |
| Customer | `customer_unique_id`. `customer_id` changes with every order |

## Modelling decisions

- **Grain first.** Every table states its grain. Items and payments are aggregated to order level *before* joining, because joining them directly would duplicate order rows and inflate revenue.
- **One review per order.** The latest review is kept, so joins cannot duplicate orders.
- **Orders without items stay in `fct_orders`.** Their item columns are `NULL`; they are excluded from revenue by the valid-order definition, not dropped.
- **No partitioning.** Clustering only. The data is small, and BigQuery sandbox partitions expire after 60 days (see the data quality log).
- **NUMERIC for money.** Avoids floating point rounding. Money columns are cast to FLOAT64 only when they are loaded into pandas.
- **Reconciliation.** Item prices are checked to sum to the same total in staging, `fct_order_items` and `fct_orders`.

## Statistical methods

**Delivery and review scores (notebook 01).**
- *Mann-Whitney U test* instead of a t-test, because review scores are ordinal and skewed towards 5.
- *Effect size:* the probability that a random on-time order scores higher than a random late one (ties count half), and Cliff's delta. With about 95,000 orders even tiny differences are "significant", so the effect size matters more than the p-value.
- *Bootstrap confidence interval* (2,000 resamples) for the difference in mean score.
- *Review timing:* the comparison is repeated on reviews written on or after the delivery date, because a late order can be reviewed before it arrives.
- *Regression with controls:* OLS of the score on the late flag, state, purchase month, log order value, log freight and number of items, with heteroskedasticity-robust (HC1) standard errors. A linear model on a 1-5 score is an approximation, used because the coefficient is easy to read.

**Customers (notebook 02).**
- *Rule-based RFM.* Frequency is almost constant (97% of customers have one order), so it is not scored in quintiles, and K-Means would only cluster on recency and spend. Recency and monetary value are scored 1-5 by quintile.
- *Cohort retention.* A cohort is the customers whose first order was in a given month. Cells beyond the end of the data are left blank, not zero. The average curve only uses months seen in at least six cohorts.
- *Second-order rates* within 30, 90 and 180 days, counting only customers with the full window, and also excluding second orders placed on the same day as the first.

**First-order experience and repeat purchase (SQL 06, notebook 03).**
- "Returned" means another valid order placed on a day *after* the first order was delivered, within 90 or 180 days of the delivery date. Orders placed before the first order arrived cannot be a reaction to it.
- *Two-proportion z-test* with Newcombe (difference) and score (relative risk) confidence intervals; *Wilson intervals* for single rates; *Cochran-Armitage trend test* across the delivery groups.
- *Mantel-Haenszel odds ratio* to compare late and on-time customers within state groups, with a Breslow-Day test for differences between the groups.
- Several comparisons were run, so p-values around 0.01-0.05 are read as suggestive.

## What the analysis does not do

- It does not establish causes. All results are associations from observational data.
- It does not use cost or margin data, so there are no profit figures.
- It does not forecast. The data covers about 20 months and one Black Friday, which is too little to learn yearly seasonality or to check a forecast.
