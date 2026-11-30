CREATE OR REPLACE TABLE olist_staging.stg_order_reviews AS
SELECT
  review_id,
  order_id,
  SAFE_CAST(review_score AS INT64) AS review_score,
  review_comment_title,
  review_comment_message,
  SAFE_CAST(review_creation_date   AS TIMESTAMP) AS review_created_at,
  SAFE_CAST(review_answer_timestamp AS TIMESTAMP) AS review_answered_at
FROM olist_raw.order_reviews
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY order_id
  ORDER BY SAFE_CAST(review_answer_timestamp AS TIMESTAMP) DESC
) = 1;
