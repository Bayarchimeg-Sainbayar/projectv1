"""
Session 9 — Answer key for exercises_session9.py

Run:  python answer_key_session9.py
Every task is implemented. Use this to check your work, not to copy before trying.
"""

import re
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
MESSY = HERE / "data" / "customer_contacts_2024.xlsx"
NULL_TOKENS = {"", "na", "n/a", "-", "null", "none", "nan"}


def load_messy() -> pd.DataFrame:
    return pd.read_excel(MESSY, skiprows=4, dtype=str)


# --- Task 1 ---
def count_null_tokens(series: pd.Series) -> int:
    norm = series.fillna("").astype(str).str.strip().str.lower()
    return int(norm.isin(NULL_TOKENS).sum())


# --- Task 2 ---
def clean_postal_code(value) -> str | float:
    if value is None or (isinstance(value, float) and pd.isna(value)):
        return np.nan
    s = str(value).strip()
    if s.lower() in NULL_TOKENS:
        return np.nan
    return s.upper()


# --- Task 3 ---
def dq_check_customer_id(df: pd.DataFrame) -> pd.Series:
    ids = pd.to_numeric(df["Customer ID"], errors="coerce")
    return (ids.notna() & (ids > 0))


# --- Task 4 ---
TYPE_LABELS = {"IN": "Individual", "SC": "Store Contact", "SP": "Sales Person",
               "EM": "Employee", "VC": "Vendor Contact", "GC": "General Contact"}


def label_person_type(code) -> str | float:
    if code is None or (isinstance(code, float) and pd.isna(code)):
        return np.nan
    key = str(code).strip().upper()
    return TYPE_LABELS.get(key, np.nan)


# --- Task 5 ---
def idempotent_load_plan() -> str:
    return (
        "Give every loaded row a load key of (_source_file, customer_id) and use a "
        "ReplacingMergeTree ordered by that key so a re-load of the same file replaces "
        "rather than appends. Alternatively, before inserting, run "
        "ALTER TABLE ... DELETE WHERE _source_file = 'customer_contacts_2024.xlsx' so the "
        "file's previous rows are removed first. Either way the load becomes safe to re-run."
    )


def _run_checks() -> None:
    raw = load_messy()
    print("Task 1 — null tokens in Title:", count_null_tokens(raw["Title"]))
    print("Task 2 — '  rh15 9ud ' ->", repr(clean_postal_code("  rh15 9ud ")),
          "| 'NA' ->", clean_postal_code("NA"))
    passes = dq_check_customer_id(raw)
    print("Task 3 — rows passing customer_id rule:", int(passes.sum()), "/", len(raw),
          "| flagged:", int((~passes).sum()))
    print("Task 4 — 'IN' ->", label_person_type("IN"), "| '??' ->", label_person_type("??"))
    print("Task 5 — plan:\n   ", idempotent_load_plan())
    print("\nAll tasks implemented.")


if __name__ == "__main__":
    _run_checks()
