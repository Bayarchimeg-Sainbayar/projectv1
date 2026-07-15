"""
Session 10 — In-class exercises (EDA on the silver layer)

Work through these AFTER the main notebook. Each task has a `TODO`. Fill it in, then run:

    python exercises_session10.py

`get_frames()` connects to ClickHouse (read-only) and returns the same `orders` and `lines`
frames you built in the notebook, so you can focus on the analysis.

Remember the EDA mindset: every answer should make you ask a *next* question.
"""

import os
from pathlib import Path

import numpy as np
import pandas as pd

SILVER = "silver"
T_HEADER, T_DETAIL = "slv_sales_sales_order_header", "slv_sales_sales_order_detail"
T_TERRITORY, T_PRODUCT = "slv_sales_sales_territory", "slv_production_product"


def _load_env():
    here = Path(__file__).resolve().parent
    for folder in [here, *here.parents]:
        candidate = folder / ".env"
        if candidate.exists():
            try:
                from dotenv import load_dotenv
                load_dotenv(candidate)
            except ModuleNotFoundError:
                for line in candidate.read_text(encoding="utf-8").splitlines():
                    line = line.strip()
                    if line and not line.startswith("#") and "=" in line:
                        k, _, v = line.partition("=")
                        os.environ.setdefault(k.strip(), v.strip())
            return
    raise FileNotFoundError("no .env found")


def get_frames():
    """Return (orders, lines) pandas frames from the silver layer."""
    _load_env()
    import clickhouse_connect
    client = clickhouse_connect.get_client(
        host=os.environ["TARGET_CLICKHOUSE_HOST"],
        port=int(os.environ.get("TARGET_CLICKHOUSE_PORT", 8123)),
        username=os.environ["TARGET_CLICKHOUSE_USERNAME"],
        password=os.environ["TARGET_CLICKHOUSE_PASSWORD"],
    )
    orders = client.query_df(f"""
        SELECT h.sales_order_id, h.order_date, h.total_due, h.is_online_order,
               t.territory_name, t.territory_group
        FROM {SILVER}.{T_HEADER} h
        LEFT JOIN {SILVER}.{T_TERRITORY} t ON t.territory_id = h.territory_id
    """)
    orders["order_date"] = pd.to_datetime(orders["order_date"]).dt.tz_localize(None)
    lines = client.query_df(f"""
        SELECT d.sales_order_id, d.order_quantity, d.unit_price, d.line_total,
               p.product_name, p.category_name
        FROM {SILVER}.{T_DETAIL} d
        LEFT JOIN {SILVER}.{T_PRODUCT} p ON p.product_id = d.product_id
    """)
    return orders, lines


# --------------------------------------------------------------------------- #
# Task 1 — Revenue by territory GROUP (not territory)                          #
# --------------------------------------------------------------------------- #
def revenue_by_group(orders: pd.DataFrame) -> pd.Series:
    """Return total `total_due` per `territory_group`, sorted descending."""
    return  (
        orders.groupby("territory_group")["total_due"]
        .sum()
        .sort_values(ascending=False)
    )

# --------------------------------------------------------------------------- #
# Task 2 — Average order value by channel                                       #
# --------------------------------------------------------------------------- #
def avg_order_by_channel(orders: pd.DataFrame) -> pd.Series:
    """Return the MEAN total_due for online vs offline orders, indexed by is_online_order."""
    return orders.groupby("is_online_order")["total_due"].mean()


# --------------------------------------------------------------------------- #
# Task 3 — Top N products by revenue                                            #
# --------------------------------------------------------------------------- #
def top_products(lines: pd.DataFrame, n: int = 10) -> pd.Series:
    """Return the top `n` products by summed `line_total`, sorted descending."""
    return (lines.groupby("product_name")["line_total"].sum()
            .sort_values(ascending=False).head(n))
# --------------------------------------------------------------------------- #
# Task 4 — Busiest calendar month (seasonality)                                 #
# --------------------------------------------------------------------------- #
def busiest_month(orders: pd.DataFrame) -> int:
    """Return the calendar month number (1–12) with the highest total revenue across all years."""
    by_month = orders.groupby(orders["order_date"].dt.month)["total_due"].sum()
    return int(by_month.idxmax())


# --------------------------------------------------------------------------- #
# Task 5 (STRETCH) — Count outlier orders by the IQR rule                        #
# --------------------------------------------------------------------------- #
def count_outlier_orders(orders: pd.DataFrame) -> int:
    """Return how many orders have total_due above Q3 + 1.5*IQR.
    Then ask yourself: are these errors, or are they the reseller business?"""
    q1, q3 = orders["total_due"].quantile([0.25, 0.75])
    iqr = q3 - q1
    threshold = q3 + 1.5 * iqr
    return int((orders["total_due"] > threshold).sum())

def _run_checks() -> None:
    print("Connecting to silver and pulling frames...")
    orders, lines = get_frames()
    print(f"orders {orders.shape}, lines {lines.shape}\n")
    results = []

    try:
        g = revenue_by_group(orders)
        results.append(("Task 1", isinstance(g, pd.Series) and g.is_monotonic_decreasing,
                        f"top group: {g.index[0]} (${g.iloc[0]/1e6:.1f}M)"))
    except Exception as e:
        results.append(("Task 1", False, f"error: {e}"))

    try:
        a = avg_order_by_channel(orders)
        offline = a.loc[False] if False in a.index else a.iloc[0]
        results.append(("Task 2", bool(a.max() > a.min() * 3),
                        f"offline avg ~${offline:,.0f} (much bigger than online)"))
    except Exception as e:
        results.append(("Task 2", False, f"error: {e}"))

    try:
        t = top_products(lines, 5)
        results.append(("Task 3", isinstance(t, pd.Series) and len(t) == 5,
                        f"#1 product: {t.index[0]}"))
    except Exception as e:
        results.append(("Task 3", False, f"error: {e}"))

    try:
        m = busiest_month(orders)
        results.append(("Task 4", m in range(1, 13), f"busiest month = {m}"))
    except Exception as e:
        results.append(("Task 4", False, f"error: {e}"))

    try:
        n = count_outlier_orders(orders)
        results.append(("Task 5", isinstance(n, (int, np.integer)) and n > 0,
                        f"{n} outlier orders by IQR rule"))
    except Exception as e:
        results.append(("Task 5", False, f"error: {e}"))

    print("Session 10 — exercise results")
    print("-" * 44)
    for name, ok, note in results:
        print(f"  {name}: {'PASS' if ok else '...'}  ({note})")
    print("-" * 44)
    print(f"  {sum(1 for _, ok, _ in results if ok)}/{len(results)} tasks complete")


if __name__ == "__main__":
    _run_checks()




