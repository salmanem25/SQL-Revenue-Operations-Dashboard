"""
build_database.py

Builds ravenstack.db from the raw CSVs and runs every SQL step in order:

  1. Load each CSV into a raw staging table (raw_*), all columns as text
  2. sql/01_schema.sql               create typed tables with primary/foreign keys
  3. sql/02_load_and_clean.sql       move data into typed tables, cleaning as it goes
  4. sql/03_data_quality_checks.sql  validate the load
  5. sql/04-08                       analysis queries, saved to results/*.csv

Usage:
    python build_database.py
"""

import sqlite3
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).parent
DATA_DIR = ROOT / "data"
SQL_DIR = ROOT / "sql"
RESULTS_DIR = ROOT / "results"
DB_PATH = ROOT / "ravenstack.db"

RAW_TABLES = {
    "raw_accounts": "ravenstack_accounts.csv",
    "raw_subscriptions": "ravenstack_subscriptions.csv",
    "raw_feature_usage": "ravenstack_feature_usage.csv",
    "raw_churn_events": "ravenstack_churn_events.csv",
    "raw_support_tickets": "ravenstack_support_tickets.csv",
}

ANALYSIS_QUERIES = {
    "03_data_quality_checks.sql": "data_quality_checks.csv",
    "04_mau_trend.sql": "mau_trend.csv",
    "05_cohort_retention.sql": "cohort_retention.csv",
    "06_revenue_by_channel.sql": "revenue_by_channel.csv",
    "07_engagement_by_channel.sql": "engagement_by_channel.csv",
    "08_churn_and_support_by_channel.sql": "churn_and_support_by_channel.csv",
}


def load_raw_tables(conn: sqlite3.Connection) -> None:
    """Load each CSV as-is into a text-only staging table."""
    for table, filename in RAW_TABLES.items():
        # keep_default_na=False keeps empty cells as '' so the cleaning step can see them
        df = pd.read_csv(DATA_DIR / filename, dtype=str, keep_default_na=False)
        df.to_sql(table, conn, if_exists="replace", index=False)
        print(f"  loaded {filename:<32} -> {table:<20} {len(df):>6,} rows")


def run_script(conn: sqlite3.Connection, filename: str) -> None:
    conn.executescript((SQL_DIR / filename).read_text())
    print(f"  ran {filename}")


def run_query(conn: sqlite3.Connection, sql_file: str, out_file: str) -> pd.DataFrame:
    df = pd.read_sql_query((SQL_DIR / sql_file).read_text(), conn)
    df.to_csv(RESULTS_DIR / out_file, index=False)
    print(f"  {sql_file:<40} -> results/{out_file}")
    return df


def main() -> None:
    RESULTS_DIR.mkdir(exist_ok=True)
    if DB_PATH.exists():
        DB_PATH.unlink()

    with sqlite3.connect(DB_PATH) as conn:
        conn.execute("PRAGMA foreign_keys = ON;")

        print("Step 1: load raw CSVs")
        load_raw_tables(conn)

        print("Step 2-3: create schema, load and clean")
        run_script(conn, "01_schema.sql")
        run_script(conn, "02_load_and_clean.sql")

        print("Step 4-5: data quality checks and analysis")
        results = {f: run_query(conn, f, out) for f, out in ANALYSIS_QUERIES.items()}

    print("\nData quality summary:")
    print(results["03_data_quality_checks.sql"].to_string(index=False))
    print(f"\nDone. Database: {DB_PATH.name}")


if __name__ == "__main__":
    main()
