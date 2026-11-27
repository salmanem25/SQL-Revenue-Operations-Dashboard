-- 08_churn_and_support_by_channel.sql
-- Uses the churn and support tables: churn rate, most common churn reason, and
-- support experience for each acquisition channel.

WITH churned AS (
    SELECT DISTINCT account_id FROM churn_events
),
reason_counts AS (
    SELECT a.referral_source AS channel, c.reason_code, COUNT(*) AS n,
           ROW_NUMBER() OVER (PARTITION BY a.referral_source ORDER BY COUNT(*) DESC) AS rn
    FROM churn_events c
    JOIN accounts a USING (account_id)
    GROUP BY a.referral_source, c.reason_code
),
support AS (
    SELECT a.referral_source AS channel,
           COUNT(t.ticket_id)                  AS tickets,
           ROUND(AVG(t.resolution_time_hours), 1) AS avg_resolution_hours,
           ROUND(AVG(t.satisfaction_score), 2) AS avg_satisfaction,   -- NULL scores ignored
           ROUND(100.0 * AVG(t.escalation_flag), 1) AS escalation_rate_pct
    FROM support_tickets t
    JOIN accounts a USING (account_id)
    GROUP BY a.referral_source
)
SELECT
    a.referral_source                                         AS channel,
    COUNT(*)                                                  AS accounts,
    ROUND(100.0 * COUNT(ch.account_id) / COUNT(*), 1)          AS pct_accounts_with_churn_event,
    rc.reason_code                                            AS top_churn_reason,
    s.tickets,
    s.avg_resolution_hours,
    s.avg_satisfaction,
    s.escalation_rate_pct
FROM accounts a
LEFT JOIN churned ch ON ch.account_id = a.account_id
LEFT JOIN reason_counts rc ON rc.channel = a.referral_source AND rc.rn = 1
LEFT JOIN support s ON s.channel = a.referral_source
GROUP BY a.referral_source
ORDER BY pct_accounts_with_churn_event;
