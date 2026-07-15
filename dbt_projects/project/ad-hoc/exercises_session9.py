"""
Session 9 — In-class exercises (Cleaning ad-hoc data → bronze/silver)

Work through these AFTER the main notebook. Each task has a `TODO`. Fill it in, then run:

    python exercises_session9.py

The self-check at the bottom tells you which tasks pass. Tasks 1–4 use only the messy file
(pandas). Task 5 is a stretch task that touches ClickHouse.

Keep the bronze/silver discipline in mind:
  - STRUCTURAL fixes (types, parsing, null tokens) belong in BRONZE.
  - BUSINESS fixes (dedup, validation, standardising) belong in SILVER.
"""

import re
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
MESSY = HERE / "data" / "customer_contacts_2024.xlsx"
NULL_TOKENS = {"", "na", "n/a", "-", "null", "none", "nan"}


def load_messy() -> pd.DataFrame:
    """Already done for you: read the messy file as raw text."""
    return pd.read_excel(MESSY, skiprows=4, dtype=str)


# --------------------------------------------------------------------------- #
# Task 1 — Count the null tokens in a column                                   #
# --------------------------------------------------------------------------- #

def count_null_tokens(series: pd.Series) -> int:
    norm = series.fillna("").astype(str).str.strip().str.lower()
    return int(norm.isin(NULL_TOKENS).sum())


# --------------------------------------------------------------------------- #
# Task 2 — Clean the postal_code column (STRUCTURAL → bronze)                   #
# --------------------------------------------------------------------------- #
def clean_postal_code(value) -> str | float:
    if value is None or (isinstance(value, float) and pd.isna(value)):
        return np.nan
    s = str(value).strip()
    if s.lower() in NULL_TOKENS:
        return np.nan
    return s.upper()


# --------------------------------------------------------------------------- #
# Task 3 — A data-quality CHECK that fails on bad rows (→ guards silver)        #
# --------------------------------------------------------------------------- #
def dq_check_customer_id(df: pd.DataFrame) -> pd.Series:
    ids = pd.to_numeric(df["Customer ID"], errors="coerce")
    return (ids.notna() & (ids > 0))
    raise NotImplementedError


# --------------------------------------------------------------------------- #
# Task 4 — Standardise person `type` codes (BUSINESS → silver)                  #
# --------------------------------------------------------------------------- #
TYPE_LABELS = {"IN": "Individual", "SC": "Store Contact", "SP": "Sales Person",
               "EM": "Employee", "VC": "Vendor Contact", "GC": "General Contact"}


def label_person_type(code) -> str | float:
    if code is None or (isinstance(code, float) and pd.isna(code)):
        return np.nan
    key = str(code).strip().upper()
    return TYPE_LABELS.get(key, np.nan)
    
# --------------------------------------------------------------------------- #
# Task 5 (STRETCH) — Make the bronze load idempotent                           #
# --------------------------------------------------------------------------- #
def idempotent_load_plan() -> str:
    return (
        "Give every loaded row a load key of (_source_file, customer_id) and use a "
        "ReplacingMergeTree ordered by that key so a re-load of the same file replaces "
        "rather than appends. Alternatively, before inserting, run "
        "ALTER TABLE ... DELETE WHERE _source_file = 'customer_contacts_2024.xlsx' so the "
        "file's previous rows are removed first. Either way the load becomes safe to re-run."
    )


# --------------------------------------------------------------------------- #
# Self-check                                                                    #
# --------------------------------------------------------------------------- #
def _run_checks() -> None:
    raw = load_messy()
    results = []

    try:
        n = count_null_tokens(raw["Title"])
        results.append(("Task 1", isinstance(n, (int, np.integer)) and n > 0,
                        f"counted {n} null tokens in Title"))
    except Exception as e:
        results.append(("Task 1", False, f"error: {e}"))

    try:
        assert clean_postal_code("  rh15 9ud ") == "RH15 9UD"
        assert pd.isna(clean_postal_code("NA"))
        results.append(("Task 2", True, "postal codes cleaned"))
    except Exception as e:
        results.append(("Task 2", False, f"error: {e}"))

    try:
        passes = dq_check_customer_id(raw)
        ok = passes.dtype == bool and passes.all()  # every real row has a valid id
        results.append(("Task 3", bool(ok), f"{int((~passes).sum())} rows flagged"))
    except Exception as e:
        results.append(("Task 3", False, f"error: {e}"))

    try:
        assert label_person_type("IN") == "Individual"
        assert pd.isna(label_person_type("??"))
        results.append(("Task 4", True, "type codes labelled"))
    except Exception as e:
        results.append(("Task 4", False, f"error: {e}"))

    explanation = idempotent_load_plan()
    results.append(("Task 5", len(explanation.strip()) > 40,
                    "explanation provided" if explanation.strip() else "no explanation yet"))

    print("\nSession 9 — exercise results")
    print("-" * 40)
    for name, ok, note in results:
        print(f"  {name}: {'PASS' if ok else '...'}  ({note})")
    passed = sum(1 for _, ok, _ in results if ok)
    print("-" * 40)
    print(f"  {passed}/{len(results)} tasks complete")


if __name__ == "__main__":
    _run_checks()

