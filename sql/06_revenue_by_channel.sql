-- 06_revenue_by_channel.sql
-- Realized revenue per account by acquisition channel.
--
-- Realized revenue for a subscription = MRR x months it was active.
-- Active subscriptions (end_date NULL) are measured up to the data cutoff, 2024-12-31.
-- Months active = days active / 30.4375 (average month length), with a 1-month minimum
-- so a subscription that started and ended in the same month still counts once.

WITH subscription_revenue AS (
    SELECT
        s.account_id,
        s.mrr_amount,
        MAX(1.0, (JULIANDAY(COALESCE(s.end_date, '2024-12-31')) - JULIANDAY(s.start_date)) / 30.4375)
            AS months_active
    FROM subscriptions s
),
account_revenue AS (
    SELECT
        a.account_id,
        a.referral_source                               AS channel,
        COUNT(sr.account_id)                            AS subscriptions,
        COALESCE(SUM(sr.mrr_amount * sr.months_active), 0) AS realized_revenue
    FROM accounts a
    LEFT JOIN subscription_revenue sr ON sr.account_id = a.account_id
    GROUP BY a.account_id, a.referral_source
)
SELECT
    channel,
    COUNT(*)                                AS accounts,
    ROUND(AVG(subscriptions), 2)            AS avg_subscriptions_per_account,
    ROUND(SUM(realized_revenue), 0)         AS total_realized_revenue,
    ROUND(AVG(realized_revenue), 0)         AS avg_revenue_per_account
FROM account_revenue
GROUP BY channel
HAVING COUNT(*) >= 5          -- ignore channels too small to compare
ORDER BY avg_revenue_per_account DESC;
