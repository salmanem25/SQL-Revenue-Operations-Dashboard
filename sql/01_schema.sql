-- 01_schema.sql
-- Creates the five typed analysis tables with primary keys and foreign keys.
-- The raw CSVs are first loaded into staging tables (raw_*) by build_database.py;
-- 02_load_and_clean.sql then moves the data into these tables.

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS support_tickets;
DROP TABLE IF EXISTS churn_events;
DROP TABLE IF EXISTS feature_usage;
DROP TABLE IF EXISTS subscriptions;
DROP TABLE IF EXISTS accounts;

CREATE TABLE accounts (
    account_id      TEXT PRIMARY KEY,
    account_name    TEXT NOT NULL,
    industry        TEXT,
    country         TEXT,
    signup_date     DATE NOT NULL,
    referral_source TEXT NOT NULL,          -- acquisition channel
    plan_tier       TEXT,
    seats           INTEGER,
    is_trial        INTEGER,                -- 1 = True, 0 = False
    churn_flag      INTEGER
);

CREATE TABLE subscriptions (
    subscription_id   TEXT PRIMARY KEY,
    account_id        TEXT NOT NULL REFERENCES accounts(account_id),
    start_date        DATE NOT NULL,
    end_date          DATE,                 -- NULL = still active
    plan_tier         TEXT,
    seats             INTEGER,
    mrr_amount        REAL NOT NULL,        -- monthly recurring revenue
    arr_amount        REAL NOT NULL,        -- annual recurring revenue (= MRR x 12)
    is_trial          INTEGER,
    upgrade_flag      INTEGER,
    downgrade_flag    INTEGER,
    churn_flag        INTEGER,
    billing_frequency TEXT,
    auto_renew_flag   INTEGER
);

-- usage_id is NOT unique in the source data (21 IDs are reused by different events),
-- so a surrogate key is used as the primary key and usage_id is kept for reference.
CREATE TABLE feature_usage (
    usage_row_id        INTEGER PRIMARY KEY,
    usage_id            TEXT NOT NULL,
    subscription_id     TEXT NOT NULL REFERENCES subscriptions(subscription_id),
    usage_date          DATE NOT NULL,
    feature_name        TEXT,
    usage_count         INTEGER,
    usage_duration_secs INTEGER,
    error_count         INTEGER,
    is_beta_feature     INTEGER
);

CREATE TABLE churn_events (
    churn_event_id           TEXT PRIMARY KEY,
    account_id               TEXT NOT NULL REFERENCES accounts(account_id),
    churn_date               DATE,
    reason_code              TEXT,
    refund_amount_usd        REAL,
    preceding_upgrade_flag   INTEGER,
    preceding_downgrade_flag INTEGER,
    is_reactivation          INTEGER,
    feedback_text            TEXT              -- NULL when no feedback was given
);

CREATE TABLE support_tickets (
    ticket_id                   TEXT PRIMARY KEY,
    account_id                  TEXT NOT NULL REFERENCES accounts(account_id),
    submitted_at                DATETIME NOT NULL,
    closed_at                   DATETIME,
    resolution_time_hours       REAL,
    priority                    TEXT,
    first_response_time_minutes INTEGER,
    satisfaction_score          REAL,          -- NULL when the customer did not rate
    escalation_flag             INTEGER
);

CREATE INDEX idx_subscriptions_account ON subscriptions(account_id);
CREATE INDEX idx_usage_subscription    ON feature_usage(subscription_id);
CREATE INDEX idx_usage_date            ON feature_usage(usage_date);
