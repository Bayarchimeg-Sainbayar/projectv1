"""
Session 10 — Homework

Goal: run the EDA loop on your own and end with WRITTEN findings — the real product of EDA.

Submit:
  1. `s10_homework_findings.md` — three findings, each one plain-language business sentence
     backed by one chart you saved to outputs/.
  2. Your completed functions in THIS file (run `python homework_session10.py`).

You may reuse get_frames() from exercises_session10.py.
"""

import numpy as np
import pandas as pd
import matplotlib.pyplot as plt
from pathlib import Path

from exercises_session10 import get_frames
outputs = Path("outputs")
outputs.mkdir(exist_ok=True)


# --------------------------------------------------------------------------- #
# H1 — Year-over-year revenue                                                    #
# --------------------------------------------------------------------------- #
def revenue_by_year(orders: pd.DataFrame) -> pd.Series:
    """Return total revenue per calendar year, indexed by year (int)."""
    return (
        orders.groupby(orders["order_date"].dt.year)["total_due"]
        .sum()
    )



# --------------------------------------------------------------------------- #
# H2 — Channel mix per territory group                                          #
# --------------------------------------------------------------------------- #
def online_share_by_group(orders: pd.DataFrame) -> pd.Series:
    """Return the share (0–1) of orders that are online, per territory_group.
    Hint: is_online_order is boolean; mean() of a boolean = its share."""
    return (
        orders.groupby("territory_group")["is_online_order"]
        .mean()
    )


# --------------------------------------------------------------------------- #
# H3 — Category that sells the most UNITS                                        #
# --------------------------------------------------------------------------- #
def category_by_units(lines: pd.DataFrame) -> pd.Series:
    """Return total order_quantity per category_name, sorted descending.
    Compare this ordering to revenue-by-category from class — they differ. Why?"""
    return (
        lines.groupby("category_name")["order_quantity"]
        .sum()
        .sort_values(ascending=False)
    )


# --------------------------------------------------------------------------- #
# Written task (s10_homework_findings.md)                                        #
# --------------------------------------------------------------------------- #
WRITTEN_TASK = """
Write THREE findings, each as ONE business sentence backed by ONE chart in outputs/:
  1. Something about GROWTH over time.
  2. Something about the ONLINE vs OFFLINE split (what is the average hiding?).
  3. Something about PRODUCT MIX (revenue leaders vs unit-volume leaders).
For each: state the number, the chart filename, and one action a manager could take.
"""

def save_charts(orders: pd.DataFrame, lines: pd.DataFrame) -> None:
    # Finding 1 — revenue by year
    y = revenue_by_year(orders)
    fig, ax = plt.subplots(figsize=(7, 4))
    ax.bar(y.index.astype(str), y / 1e6, color="#378ADD")
    ax.set_title("Annual revenue ($M)")
    ax.set_ylabel("Revenue ($M)")
    ax.yaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"${v:.0f}M"))
    fig.tight_layout()
    fig.savefig(outputs / "finding1_revenue_by_year.png", dpi=150)
    plt.close(fig)

    # Finding 2 — avg order value by channel
    a = orders.groupby("is_online_order")["total_due"].mean()
    a.index = a.index.map({False: "Offline", True: "Online"})
    fig, ax = plt.subplots(figsize=(5, 3))
    bars = ax.barh(a.index, a, color=["#1D9E75", "#9FE1CB"])
    ax.set_title("Average order value by channel")
    ax.xaxis.set_major_formatter(plt.FuncFormatter(lambda v, _: f"${v:,.0f}"))
    ax.bar_label(bars, fmt="${:,.0f}", padding=4)
    fig.tight_layout()
    fig.savefig(outputs / "finding2_channel_avg_order.png", dpi=150)
    plt.close(fig)

    # Finding 3 — revenue vs units by category
    rev = lines.groupby("category_name")["line_total"].sum().sort_values(ascending=False)
    units = lines.groupby("category_name")["order_quantity"].sum().reindex(rev.index)
    fig, ax1 = plt.subplots(figsize=(7, 4))
    x = range(len(rev))
    ax1.bar(x, rev / 1e6, color="#D85A30", label="Revenue ($M)")
    ax1.set_xticks(x)
    ax1.set_xticklabels(rev.index, rotation=20, ha="right")
    ax1.set_ylabel("Revenue ($M)")
    ax2 = ax1.twinx()
    ax2.plot(x, units / 1e3, "o--", color="#533C1D", label="Units (k)")
    ax2.set_ylabel("Units (thousands)")
    lines1, labels1 = ax1.get_legend_handles_labels()
    lines2, labels2 = ax2.get_legend_handles_labels()
    ax1.legend(lines1 + lines2, labels1 + labels2, loc="upper right")
    fig.suptitle("Revenue vs unit volume by category")
    fig.tight_layout()
    fig.savefig(outputs / "finding3_product_mix.png", dpi=150)
    plt.close(fig)

def _run_checks() -> None:
    orders, lines = get_frames()
    try:
        y = revenue_by_year(orders)
        assert y.index.min() >= 2000 and y.iloc[0] >= 0
        print("H1 revenue_by_year: PASS")
        print((y / 1e6).round(1).to_string(), "\n")
    except Exception as e:
        print(f"H1 revenue_by_year: ... ({e})")

    try:
        s = online_share_by_group(orders)
        assert (s.between(0, 1)).all()
        print("H2 online_share_by_group: PASS")
        print(s.round(2).to_string(), "\n")
    except Exception as e:
        print(f"H2 online_share_by_group: ... ({e})")

    try:
        c = category_by_units(lines)
        assert c.is_monotonic_decreasing
        print("H3 category_by_units: PASS")
        print(c.to_string(), "\n")
    except Exception as e:
        print(f"H3 category_by_units: ... ({e})")

    save_charts(orders, lines)
    print(WRITTEN_TASK)


if __name__ == "__main__":
    _run_checks()



