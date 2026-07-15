"""
Session 10 — Answer key for exercises_session10.py

Run:  python answer_key_session10.py
"""

import numpy as np
import pandas as pd

from exercises_session10 import get_frames


def revenue_by_group(orders: pd.DataFrame) -> pd.Series:
    return (orders.groupby("territory_group")["total_due"].sum()
            .sort_values(ascending=False))


def avg_order_by_channel(orders: pd.DataFrame) -> pd.Series:
    return orders.groupby("is_online_order")["total_due"].mean()


def top_products(lines: pd.DataFrame, n: int = 10) -> pd.Series:
    return (lines.groupby("product_name")["line_total"].sum()
            .sort_values(ascending=False).head(n))


def busiest_month(orders: pd.DataFrame) -> int:
    by_month = orders.groupby(orders["order_date"].dt.month)["total_due"].sum()
    return int(by_month.idxmax())


def count_outlier_orders(orders: pd.DataFrame) -> int:
    q1, q3 = orders["total_due"].quantile([0.25, 0.75])
    iqr = q3 - q1
    threshold = q3 + 1.5 * iqr
    return int((orders["total_due"] > threshold).sum())


def _run_checks() -> None:
    orders, lines = get_frames()
    print("Task 1 — revenue by group ($M):")
    print((revenue_by_group(orders) / 1e6).round(1).to_string(), "\n")

    avg = avg_order_by_channel(orders).rename({False: "offline", True: "online"})
    print("Task 2 — avg order by channel:")
    print(avg.round(0).to_string(), "\n")

    print("Task 3 — top 5 products by revenue:")
    print((top_products(lines, 5) / 1e6).round(2).to_string(), "\n")

    print("Task 4 — busiest calendar month:", busiest_month(orders))

    n = count_outlier_orders(orders)
    print(f"Task 5 — outlier orders (IQR rule): {n} "
          f"({n/len(orders)*100:.1f}% of orders) — these are mostly the reseller business.")


if __name__ == "__main__":
    _run_checks()
