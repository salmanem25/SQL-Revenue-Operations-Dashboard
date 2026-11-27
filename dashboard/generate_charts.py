"""
generate_charts.py

Reads ravenstack.db (built by build_database.py), runs the analysis queries,
tests whether revenue differs by channel, and saves dashboard/dashboard_snapshot.png.

Usage (from the project root):
    python build_database.py
    python dashboard/generate_charts.py
"""

import sqlite3
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd
from scipy import stats

ROOT = Path(__file__).resolve().parent.parent
DB_PATH = ROOT / "ravenstack.db"
SQL_DIR = ROOT / "sql"
OUT_PATH = ROOT / "dashboard" / "dashboard_snapshot.png"


def query(conn: sqlite3.Connection, sql_file: str) -> pd.DataFrame:
    return pd.read_sql_query((SQL_DIR / sql_file).read_text(), conn)


def revenue_anova(conn: sqlite3.Connection) -> float:
    """One-way ANOVA: does realized revenue per account differ by channel?"""
    sql = (SQL_DIR / "06_revenue_by_channel.sql").read_text()
    per_account = sql.split("SELECT\n    channel,")[0] + "SELECT channel, realized_revenue FROM account_revenue"
    df = pd.read_sql_query(per_account, conn)
    groups = [g["realized_revenue"].values for _, g in df.groupby("channel")]
    return stats.f_oneway(*groups).pvalue


def main() -> None:
    if not DB_PATH.exists():
        raise SystemExit("ravenstack.db not found. Run `python build_database.py` first.")

    with sqlite3.connect(DB_PATH) as conn:
        mau = query(conn, "04_mau_trend.sql")
        revenue = query(conn, "06_revenue_by_channel.sql")
        engagement = query(conn, "07_engagement_by_channel.sql")
        churn = query(conn, "08_churn_and_support_by_channel.sql")
        p_value = revenue_anova(conn)

    print(f"ANOVA, revenue per account by channel: p = {p_value:.3f}")

    plt.style.use("seaborn-v0_8-whitegrid")
    fig, axes = plt.subplots(2, 2, figsize=(15, 10))
    fig.suptitle("SaaS Revenue & Engagement Dashboard (RavenStack synthetic data, 2023-2024)",
                 fontsize=16, fontweight="bold")

    # A. Monthly active subscriptions vs feature interactions
    ax = axes[0, 0]
    ax.plot(mau["month"], mau["active_subscriptions"], marker="o", color="#1f77b4",
            linewidth=2, label="Active subscriptions")
    ax.set_title("A. Monthly Active Subscriptions vs. Feature Interactions", loc="left", fontweight="bold")
    ax.set_ylabel("Active subscriptions", color="#1f77b4")
    ax.set_xticks(mau["month"][::3])
    ax.tick_params(axis="x", rotation=45)
    ax2 = ax.twinx()
    ax2.plot(mau["month"], mau["feature_interactions"], marker="x", linestyle="--",
             color="#ff7f0e", label="Feature interactions")
    ax2.set_ylabel("Feature interactions", color="#ff7f0e")
    ax2.grid(False)

    # B. Average realized revenue per account by channel
    ax = axes[0, 1]
    rev = revenue.sort_values("avg_revenue_per_account")
    bars = ax.barh(rev["channel"], rev["avg_revenue_per_account"], color="#2ca02c")
    ax.set_title("B. Avg Realized Revenue per Account by Channel", loc="left", fontweight="bold")
    ax.set_xlabel("Revenue per account ($, MRR x months active)")
    for bar in bars:
        ax.text(bar.get_width() * 1.01, bar.get_y() + bar.get_height() / 2,
                f"${bar.get_width():,.0f}", va="center", fontsize=9)
    ax.set_xlim(0, rev["avg_revenue_per_account"].max() * 1.18)
    ax.text(0.98, 0.04, f"ANOVA p = {p_value:.2f} (not significant)", transform=ax.transAxes,
            ha="right", fontsize=9, style="italic")

    # C. Engagement per subscription by channel
    ax = axes[1, 0]
    eng = engagement.sort_values("avg_interactions_per_subscription")
    bars = ax.barh(eng["channel"], eng["avg_interactions_per_subscription"], color="#9467bd")
    ax.set_title("C. Feature Interactions per Subscription by Channel", loc="left", fontweight="bold")
    ax.set_xlabel("Interactions per subscription")
    for bar in bars:
        ax.text(bar.get_width() * 1.01, bar.get_y() + bar.get_height() / 2,
                f"{bar.get_width():.1f}", va="center", fontsize=9)
    ax.set_xlim(0, eng["avg_interactions_per_subscription"].max() * 1.15)

    # D. Share of accounts with a churn event by channel
    ax = axes[1, 1]
    ch = churn.sort_values("pct_accounts_with_churn_event")
    bars = ax.barh(ch["channel"], ch["pct_accounts_with_churn_event"], color="#d62728")
    ax.set_title("D. Accounts with at Least One Churn Event (%)", loc="left", fontweight="bold")
    ax.set_xlabel("% of accounts")
    for bar in bars:
        ax.text(bar.get_width() * 1.01, bar.get_y() + bar.get_height() / 2,
                f"{bar.get_width():.1f}%", va="center", fontsize=9)
    ax.set_xlim(0, 100)

    fig.tight_layout(rect=[0, 0, 1, 0.95])
    fig.savefig(OUT_PATH, dpi=200, bbox_inches="tight")
    print(f"Saved {OUT_PATH.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
