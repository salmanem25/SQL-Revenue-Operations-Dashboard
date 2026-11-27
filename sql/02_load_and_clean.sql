-- 02_load_and_clean.sql
-- Moves data from the raw staging tables into the typed tables, cleaning as it goes:
--   * empty strings -> NULL (NULLIF)
--   * 'True'/'False' text -> 1/0 integers
--   * numeric text -> REAL/INTEGER

PRAGMA foreign_keys = ON;

INSERT INTO accounts
SELECT account_id, account_name, industry, country, signup_date, referral_source,
       plan_tier, CAST(seats AS INTEGER),
       is_trial = 'True', churn_flag = 'True'
FROM raw_accounts;

INSERT INTO subscriptions
SELECT subscription_id, account_id, start_date, NULLIF(end_date, ''),
       plan_tier, CAST(seats AS INTEGER),
       CAST(mrr_amount AS REAL), CAST(arr_amount AS REAL),
       is_trial = 'True', upgrade_flag = 'True', downgrade_flag = 'True',
       churn_flag = 'True', billing_frequency, auto_renew_flag = 'True'
FROM raw_subscriptions;

INSERT INTO feature_usage (usage_id, subscription_id, usage_date, feature_name,
                           usage_count, usage_duration_secs, error_count, is_beta_feature)
SELECT usage_id, subscription_id, usage_date, feature_name,
       CAST(usage_count AS INTEGER), CAST(usage_duration_secs AS INTEGER),
       CAST(error_count AS INTEGER), is_beta_feature = 'True'
FROM raw_feature_usage;

INSERT INTO churn_events
SELECT churn_event_id, account_id, NULLIF(churn_date, ''), reason_code,
       CAST(refund_amount_usd AS REAL),
       preceding_upgrade_flag = 'True', preceding_downgrade_flag = 'True',
       is_reactivation = 'True', NULLIF(feedback_text, '')
FROM raw_churn_events;

INSERT INTO support_tickets
SELECT ticket_id, account_id, submitted_at, NULLIF(closed_at, ''),
       CAST(resolution_time_hours AS REAL), priority,
       CAST(first_response_time_minutes AS INTEGER),
       CAST(NULLIF(satisfaction_score, '') AS REAL),
       escalation_flag = 'True'
FROM raw_support_tickets;
