# SaaS Revenue & Engagement Analysis (SQL + Python)

**Author:** Salman Rashid
**Tools:** SQLite · SQL (CTEs, window functions, joins) · Python (pandas, matplotlib, SciPy)

An end-to-end SQL analysis of a SaaS company's customers: load and validate five related tables (33,100 rows), clean them into a typed relational schema, and answer one business question:

> **Do customers from organic and partner channels generate more revenue and use the product more than customers from paid ads and events?**

**Short answer: no.** After calculating revenue correctly (MRR × months active), the differences between channels are small and not statistically significant (ANOVA p = 0.55). Engagement per subscription is nearly identical across channels. The one real difference is churn: ads-acquired accounts are the least likely to have a churn event.

![Dashboard](dashboard/dashboard_snapshot.png)

---

## 1. Data

**Source:** RavenStack, a synthetic SaaS dataset (fictional companies, 2023–2024). [Add the link to where you downloaded the dataset.]

| Table | Rows | What it holds |
|---|---:|---|
| `accounts` | 500 | Customer companies, industry, country, acquisition channel (`referral_source`) |
| `subscriptions` | 5,000 | Plan, seats, MRR/ARR, start and end dates (NULL end = still active) |
| `feature_usage` | 25,000 | Product usage events: feature, count, duration, errors |
| `churn_events` | 600 | Churn date, reason, refund, feedback |
| `support_tickets` | 2,000 | Priority, resolution time, satisfaction score, escalation |

---

## 2. Repository

```
.
├── build_database.py                       # Builds ravenstack.db and runs every SQL step
├── data/                                   # Raw CSVs (source data, unchanged)
├── sql/
│   ├── 01_schema.sql                       # Typed tables with primary and foreign keys
│   ├── 02_load_and_clean.sql               # Staging -> typed tables; '' -> NULL; True/False -> 1/0
│   ├── 03_data_quality_checks.sql          # Row counts, orphans, duplicates, logic checks
│   ├── 04_mau_trend.sql                    # Monthly active subscriptions and interactions
│   ├── 05_cohort_retention.sql             # Activity rate by subscription cohort
│   ├── 06_revenue_by_channel.sql           # Realized revenue (MRR x months active) by channel
│   ├── 07_engagement_by_channel.sql        # Feature interactions by channel
│   └── 08_churn_and_support_by_channel.sql # Churn rate, top reason, support metrics by channel
├── results/                                # CSV output of each query
├── dashboard/
│   ├── generate_charts.py                  # Reads the database, runs ANOVA, draws the dashboard
│   └── dashboard_snapshot.png
├── requirements.txt
└── README.md
```

---

## 3. How to Run

```bash
pip install -r requirements.txt
python build_database.py              # builds ravenstack.db, runs all SQL, writes results/*.csv
python dashboard/generate_charts.py   # saves dashboard/dashboard_snapshot.png
```

Everything rebuilds from the raw CSVs, so the results can be reproduced exactly.

---

## 4. Method

1. **Staging:** each CSV is loaded as text into a `raw_*` table, so nothing is changed during import.
2. **Schema:** `01_schema.sql` creates typed tables with primary keys, foreign keys and indexes.
3. **Cleaning:** `02_load_and_clean.sql` converts empty strings to `NULL`, `True`/`False` text to 1/0, and numeric text to numbers while moving the data into the typed tables.
4. **Validation:** `03_data_quality_checks.sql` confirms every row loaded and checks for orphan keys, duplicates and logical errors.
5. **Analysis:** queries 04–08 answer the business question, and `generate_charts.py` tests whether the revenue differences are statistically significant.

### Data quality findings

| Check | Result |
|---|---:|
| Rows lost between raw and typed tables | 0 |
| Orphan foreign keys (all four relationships) | 0 |
| Exact duplicate usage rows | 0 |
| `usage_id` values reused by different events | **21** |
| Subscriptions ending before they start | 0 |
| ARR ≠ MRR × 12 | 0 |
| Subscriptions still active (no end date) | 4,514 |
| Support tickets without a satisfaction score | 825 |

The 21 reused `usage_id`s belong to different events (different subscriptions, dates and features), so they are not duplicates. All rows are kept, and `feature_usage` uses a surrogate key (`usage_row_id`) instead of `usage_id` as its primary key.

### Key definitions

- **Active subscription (monthly):** a subscription with at least one usage event that month.
- **Realized revenue:** `MRR × months active`, where months active = days between start and end date ÷ 30.4375 (minimum 1). Active subscriptions are measured to the data cutoff, 2024-12-31.
- **Churn rate:** share of accounts with at least one churn event.

---

## 5. Results

**Engagement over time.** Monthly active subscriptions ranged from **868 to 1,027**, peaking in **October 2024** (1,027 subscriptions, 11,450 feature interactions). Usage was stable across both years with no clear upward or downward trend.

**Revenue by channel** (average realized revenue per account):

| Channel | Accounts | Subscriptions / account | Avg revenue / account |
|---|---:|---:|---:|
| Ads | 98 | 10.2 | $127,186 |
| Partner | 89 | 9.96 | $122,969 |
| Organic | 114 | 10.26 | $121,918 |
| Other | 103 | 9.97 | $110,846 |
| Event | 96 | 9.55 | $100,406 |

A one-way ANOVA finds **no significant difference** between channels (p = 0.55). Revenue per account varies widely within every channel (standard deviation of about $90K–$150K), so the channel averages overlap heavily.

**Engagement by channel.** Feature interactions per subscription range only from **49.3 to 51.2** across channels.

**Churn and support by channel.**

| Channel | Accounts with a churn event | Top churn reason | Avg satisfaction (1–5) |
|---|---:|---|---:|
| Ads | 60.2% | features | 3.90 |
| Event | 70.8% | support | 3.97 |
| Other | 70.9% | features | 3.96 |
| Organic | 74.6% | support | 3.99 |
| Partner | 75.3% | unknown | 4.11 |

### What this means

- **The hypothesis is not supported.** Organic and partner customers do not generate significantly more revenue or use the product more than ads or event customers.
- **Ads-acquired accounts churn the least** in this data (60% vs. 71–75% for the other channels). That is worth investigating before cutting ad spend.
- **Recommendation:** don't reallocate the marketing budget based on lifetime value by channel alone. A better next step is to compare **acquisition cost** by channel, which this dataset doesn't include, and to look at why event and support-related churn is high.

---

## 6. Limitations

- **Synthetic data.** RavenStack is generated data, so the results show the method, not real market behavior.
- **Sampled usage.** `feature_usage` has about 5 events per subscription, so the cohort analysis (`05_cohort_retention.sql`) shows monthly activity rates, not a strict survival curve.
- **No acquisition cost.** Without marketing spend per channel, true ROI (LTV ÷ CAC) can't be calculated.
- **Simplified revenue.** Realized revenue assumes MRR is constant for each subscription's full term and ignores refunds, discounts and plan changes within a subscription.

---

## 7. License

MIT. See `LICENSE`. The dataset is subject to its original source's terms.
