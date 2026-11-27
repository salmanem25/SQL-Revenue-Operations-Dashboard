-- 04_mau_trend.sql
-- Monthly active subscriptions (distinct subscriptions with any feature usage in the month)
-- and total feature interactions per month.

SELECT
    STRFTIME('%Y-%m', usage_date)  AS month,
    COUNT(DISTINCT subscription_id) AS active_subscriptions,
    SUM(usage_count)               AS feature_interactions
FROM feature_usage
GROUP BY month
ORDER BY month;
