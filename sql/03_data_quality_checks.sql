-- 03_data_quality_checks.sql
-- One row per check. Every check except the informational ones should return 0 issues.

SELECT 'row count: accounts'        AS check_name, COUNT(*) AS result FROM accounts
UNION ALL SELECT 'row count: subscriptions',   COUNT(*) FROM subscriptions
UNION ALL SELECT 'row count: feature_usage',   COUNT(*) FROM feature_usage
UNION ALL SELECT 'row count: churn_events',    COUNT(*) FROM churn_events
UNION ALL SELECT 'row count: support_tickets', COUNT(*) FROM support_tickets

-- Rows lost between staging and typed tables (should be 0)
UNION ALL SELECT 'rows lost in load (all tables)',
    (SELECT COUNT(*) FROM raw_accounts)      - (SELECT COUNT(*) FROM accounts)
  + (SELECT COUNT(*) FROM raw_subscriptions) - (SELECT COUNT(*) FROM subscriptions)
  + (SELECT COUNT(*) FROM raw_feature_usage) - (SELECT COUNT(*) FROM feature_usage)
  + (SELECT COUNT(*) FROM raw_churn_events)  - (SELECT COUNT(*) FROM churn_events)
  + (SELECT COUNT(*) FROM raw_support_tickets) - (SELECT COUNT(*) FROM support_tickets)

-- Reused usage IDs (informational: different events sharing one ID, all rows kept)
UNION ALL SELECT 'feature_usage: usage_ids reused by >1 event',
    COUNT(*) FROM (SELECT usage_id FROM feature_usage GROUP BY usage_id HAVING COUNT(*) > 1)

-- Exact duplicate rows (should be 0)
UNION ALL SELECT 'feature_usage: exact duplicate rows',
    COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT usage_id, subscription_id, usage_date,
                feature_name, usage_count, usage_duration_secs, error_count, is_beta_feature
                FROM feature_usage))
    FROM feature_usage

-- Orphan foreign keys (should be 0)
UNION ALL SELECT 'orphans: subscriptions without account',
    COUNT(*) FROM subscriptions s LEFT JOIN accounts a USING (account_id) WHERE a.account_id IS NULL
UNION ALL SELECT 'orphans: usage without subscription',
    COUNT(*) FROM feature_usage f LEFT JOIN subscriptions s USING (subscription_id) WHERE s.subscription_id IS NULL
UNION ALL SELECT 'orphans: churn events without account',
    COUNT(*) FROM churn_events c LEFT JOIN accounts a USING (account_id) WHERE a.account_id IS NULL
UNION ALL SELECT 'orphans: tickets without account',
    COUNT(*) FROM support_tickets t LEFT JOIN accounts a USING (account_id) WHERE a.account_id IS NULL

-- Leftover empty strings after cleaning (should be 0)
UNION ALL SELECT 'empty strings left in date/score fields',
    (SELECT COUNT(*) FROM subscriptions   WHERE end_date = '')
  + (SELECT COUNT(*) FROM churn_events    WHERE churn_date = '')
  + (SELECT COUNT(*) FROM support_tickets WHERE closed_at = '' OR satisfaction_score = '')

-- Logical checks (should be 0)
UNION ALL SELECT 'subscriptions ending before they start',
    COUNT(*) FROM subscriptions WHERE end_date < start_date
UNION ALL SELECT 'ARR not equal to MRR x 12',
    COUNT(*) FROM subscriptions WHERE ABS(arr_amount - mrr_amount * 12) > 0.01

-- Informational
UNION ALL SELECT 'subscriptions still active (end_date NULL)',
    COUNT(*) FROM subscriptions WHERE end_date IS NULL
UNION ALL SELECT 'tickets without a satisfaction score',
    COUNT(*) FROM support_tickets WHERE satisfaction_score IS NULL;
