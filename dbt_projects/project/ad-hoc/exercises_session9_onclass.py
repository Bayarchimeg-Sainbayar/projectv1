"""
Session 9 — In-class exercises (Data Quality & Testing)

Fill in each function. Check yourself against answer_key_session9.py.
You can work entirely offline using the sample frame below — no database needed.

Run:  python exercises_session9.py
"""
import re

import numpy as np
import pandas as pd

EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")
ALLOWED_STATES = {
    "California", "Washington", "Oregon", "New York", "Texas",
    "Florida", "Arizona", "Utah", "Colorado", "Illinois",
}


def sample_silver() -> pd.DataFrame:
    """A 4-row stand-in for silver.adhoc_customer_contacts with deliberate problems."""
    return pd.DataFrame({
        "customer_id":    [1, 2, 3, 4],
        "email":          ["a@x.com", "bad(at)x.com", "c@y.com", "d@z.con"],
        "email_is_valid": [True, False, True, False],
        "ytd_purchases":  [100.0, -25.0, 0.0, 5000.0],
        "last_updated":   pd.to_datetime(["2024-01-01", "2024-02-01", None, "2024-03-01"]),
        "state_province": ["California", "CA", "Texas", "Mars"],
    })


# Task 1 (completeness): return the number of null values in `series`.
def count_nulls(series: pd.Series) -> int:
    raise NotImplementedError  # TODO


# Task 2 (validity): return True if `value` is a syntactically valid email, else False.
def is_valid_email(value) -> bool:
    raise NotImplementedError  # TODO


# Task 3 (consistency): return how many rows have a negative ytd_purchases.
def negative_rows(df: pd.DataFrame) -> int:
    raise NotImplementedError  # TODO


# Task 4 (uniqueness): return True if `key` is unique across df.
def has_unique_key(df: pd.DataFrame, key: str = "customer_id") -> bool:
    raise NotImplementedError  # TODO


# Task 5 (audit): return a DataFrame with one row per check and columns
#   [layer, check_name, dimension, n_checked, n_failed, status]
# Suggested checks: customer_id_unique, email_valid, ytd_non_negative,
#   last_updated_present, state_in_allowed_set. status is "PASS" when n_failed == 0.
def quality_report(df: pd.DataFrame) -> pd.DataFrame:
    raise NotImplementedError  # TODO


if __name__ == "__main__":
    df = sample_silver()
    print("Fill in the functions, then compare your output with answer_key_session9.py")
    # Uncomment as you implement each task:
    # print("Task 1:", count_nulls(df["last_updated"]))
    # print("Task 2:", is_valid_email("a@x.com"), is_valid_email("bad(at)x.com"))
    # print("Task 3:", negative_rows(df))
    # print("Task 4:", has_unique_key(df))
    # print(quality_report(df).to_string(index=False))
