-- 05_cohort_retention.sql
-- Subscription cohorts by start month. For each month after start, shows how many
-- subscriptions in the cohort logged usage, and that number as a % of cohort size.
--
-- Note: feature_usage is a sample of activity (about 5 usage rows per subscription),
-- so "active" means "logged at least one usage event that month". Percentages can rise
-- and fall month to month; read them as activity rates, not a strict survival curve.

WITH cohorts AS (
    SELECT subscription_id,
           STRFTIME('%Y-%m', start_date) AS cohort_month
    FROM subscriptions
),
cohort_size AS (
    SELECT cohort_month, COUNT(*) AS subscriptions_in_cohort
    FROM cohorts
    GROUP BY cohort_month
),
activity AS (
    SELECT DISTINCT subscription_id,
           STRFTIME('%Y-%m', usage_date) AS activity_month
    FROM feature_usage
),
cohort_activity AS (
    SELECT c.cohort_month,
           (CAST(SUBSTR(a.activity_month, 1, 4) AS INTEGER) - CAST(SUBSTR(c.cohort_month, 1, 4) AS INTEGER)) * 12
         + (CAST(SUBSTR(a.activity_month, 6, 2) AS INTEGER) - CAST(SUBSTR(c.cohort_month, 6, 2) AS INTEGER))
               AS months_since_start,
           c.subscription_id
    FROM cohorts c
    JOIN activity a ON a.subscription_id = c.subscription_id
)
SELECT ca.cohort_month,
       ca.months_since_start,
       cs.subscriptions_in_cohort,
       COUNT(DISTINCT ca.subscription_id) AS active_subscriptions,
       ROUND(100.0 * COUNT(DISTINCT ca.subscription_id) / cs.subscriptions_in_cohort, 1) AS pct_active
FROM cohort_activity ca
JOIN cohort_size cs ON cs.cohort_month = ca.cohort_month
WHERE ca.months_since_start >= 0
GROUP BY ca.cohort_month, ca.months_since_start
ORDER BY ca.cohort_month, ca.months_since_start;
