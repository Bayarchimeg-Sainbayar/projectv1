"""
Session 9 — Answer key for exercises_session9.py

Run:  python answer_key_session9.py

Offline-friendly: uses a tiny in-memory frame shaped like silver, so you can check your
data-quality logic without a database connection. Use this to check your work, not to copy
before trying.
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


# --- Task 1: completeness — count nulls in a column ---
def count_nulls(series: pd.Series) -> int:
    return int(series.isna().sum())


# --- Task 2: validity — is this a syntactically valid email? ---
def is_valid_email(value) -> bool:
    if not isinstance(value, str):
        return False
    return bool(EMAIL_RE.match(value.strip()))


# --- Task 3: consistency — how many rows have negative ytd_purchases? ---
def negative_rows(df: pd.DataFrame) -> int:
    return int((df["ytd_purchases"] < 0).sum())


# --- Task 4: uniqueness — is the key unique across the frame? ---
def has_unique_key(df: pd.DataFrame, key: str = "customer_id") -> bool:
    return bool(df[key].is_unique)


# --- Task 5: audit — one row per check ---
def quality_report(df: pd.DataFrame) -> pd.DataFrame:
    rows = [
        ("silver", "customer_id_unique", "uniqueness",
         len(df), 0 if has_unique_key(df) else int(df["customer_id"].duplicated().sum())),
        ("silver", "email_valid", "validity",
         len(df), int((~df["email"].map(is_valid_email)).sum())),
        ("silver", "ytd_non_negative", "consistency", len(df), negative_rows(df)),
        ("silver", "last_updated_present", "completeness", len(df), count_nulls(df["last_updated"])),
        ("silver", "state_in_allowed_set", "validity",
         len(df), int((~df["state_province"].isin(ALLOWED_STATES)).sum())),
    ]
    out = pd.DataFrame(rows, columns=["layer", "check_name", "dimension", "n_checked", "n_failed"])
    out["status"] = np.where(out["n_failed"] == 0, "PASS", "FAIL")
    return out


def _run() -> None:
    df = sample_silver()
    print("Task 1 — nulls in last_updated:", count_nulls(df["last_updated"]))
    print("Task 2 — is_valid_email('a@x.com'):", is_valid_email("a@x.com"),
          "| 'bad(at)x.com':", is_valid_email("bad(at)x.com"))
    print("Task 3 — negative ytd rows:", negative_rows(df))
    print("Task 4 — customer_id unique:", has_unique_key(df))
    print("Task 5 — quality report:")
    print(quality_report(df).to_string(index=False))
    print("\nAll tasks implemented.")


if __name__ == "__main__":
    _run()
