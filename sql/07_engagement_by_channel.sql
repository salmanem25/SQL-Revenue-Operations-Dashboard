-- 07_engagement_by_channel.sql
-- Tests the second half of the hypothesis: do organic and partner accounts use the
-- product more? Engagement = feature interactions per account, and per subscription.

WITH account_usage AS (
    SELECT
        a.account_id,
        a.referral_source                  AS channel,
        COUNT(DISTINCT s.subscription_id)  AS subscriptions,
        COALESCE(SUM(f.usage_count), 0)    AS feature_interactions,
        COALESCE(SUM(f.error_count), 0)    AS errors
    FROM accounts a
    LEFT JOIN subscriptions s ON s.account_id = a.account_id
    LEFT JOIN feature_usage f ON f.subscription_id = s.subscription_id
    GROUP BY a.account_id, a.referral_source
)
SELECT
    channel,
    COUNT(*)                                                   AS accounts,
    ROUND(AVG(feature_interactions), 1)                        AS avg_interactions_per_account,
    ROUND(1.0 * SUM(feature_interactions) / SUM(subscriptions), 2) AS avg_interactions_per_subscription,
    ROUND(100.0 * SUM(errors) / NULLIF(SUM(feature_interactions), 0), 2) AS error_rate_pct
FROM account_usage
GROUP BY channel
ORDER BY avg_interactions_per_account DESC;
