"""
Session 9 — Homework

Goal: prove you can take the *same* ad-hoc file and produce a clean, documented silver table
on your own — and explain the bronze/silver boundary in writing.

Submit:
  1. A short markdown/text file `s9_homework_answers.md` answering the WRITTEN questions below.
  2. Your completed functions in THIS file (run `python homework_session9.py` — checks at bottom).

You may reuse any helper from the notebook or answer_key_session9.py.
"""

import re
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
MESSY = HERE / "data" / "customer_contacts_2024.xlsx"
NULL_TOKENS = {"", "na", "n/a", "-", "null", "none", "nan"}


# --------------------------------------------------------------------------- #
# H1 — Full structural pass (bronze)                                            #
# --------------------------------------------------------------------------- #
def to_bronze(path: Path = MESSY) -> pd.DataFrame:
    """Return a typed bronze dataframe from the messy file.

    Requirements (all STRUCTURAL):
      - read with skiprows=4
      - snake_case the column names; rename the email column to 'email'
      - convert null tokens to NaN
      - customer_id and store_id -> nullable integer (Int64)
      - last_updated -> datetime (handle the Excel serial-number format)
      - ytd_purchases -> float (handle '$', commas, and '(...)' negatives)
      - KEEP duplicate rows (do not dedup here)
    """
    # TODO: implement
    raise NotImplementedError


# --------------------------------------------------------------------------- #
# H2 — Business pass (silver)                                                    #
# --------------------------------------------------------------------------- #
def to_silver(bronze: pd.DataFrame) -> pd.DataFrame:
    """Return a clean silver dataframe from a bronze dataframe.

    Requirements (all BUSINESS):
      - add boolean column 'email_is_valid'
      - title-case first_name / last_name
      - deduplicate to one row per customer_id (keep most recent last_updated)
    """
    # TODO: implement
    raise NotImplementedError


# --------------------------------------------------------------------------- #
# H3 — One quality metric                                                       #
# --------------------------------------------------------------------------- #
def pct_valid_email(silver: pd.DataFrame) -> float:
    """Return the percentage (0–100, rounded to 1 dp) of silver rows with a valid email."""
    # TODO: implement
    raise NotImplementedError


# --------------------------------------------------------------------------- #
# Written questions (answer in s9_homework_answers.md)                          #
# --------------------------------------------------------------------------- #
WRITTEN_QUESTIONS = """
Q1. In one paragraph: why did we keep duplicate rows in bronze instead of fixing them right away?
Q2. Give one structural problem and one business problem from this file, and say which layer
    fixes each and why.
Q3. The Meltano -> bronze -> dbt -> silver pipeline already exists. Why does an ad-hoc file like
    this one still show up in real companies, and what is the risk of NOT bringing it into the
    warehouse?
"""


def _run_checks() -> None:
    try:
        bronze = to_bronze()
        assert bronze["customer_id"].dtype.name == "Int64"
        assert str(bronze["last_updated"].dtype).startswith("datetime")
        assert bronze["ytd_purchases"].dtype.kind == "f"
        has_dupes = bool(bronze["customer_id"].duplicated(keep=False).any())
        print(f"H1 to_bronze: PASS ({len(bronze)} rows, dupes kept = {has_dupes})")
    except Exception as e:
        print(f"H1 to_bronze: ... ({e})")
        return

    try:
        silver = to_silver(bronze)
        assert int(silver["customer_id"].duplicated().sum()) == 0
        assert "email_is_valid" in silver.columns
        print(f"H2 to_silver: PASS ({len(silver)} rows, 0 duplicates)")
    except Exception as e:
        print(f"H2 to_silver: ... ({e})")
        return

    try:
        pct = pct_valid_email(silver)
        assert 0 <= pct <= 100
        print(f"H3 pct_valid_email: PASS ({pct}% valid)")
    except Exception as e:
        print(f"H3 pct_valid_email: ... ({e})")

    print("\nDon't forget the written questions:")
    print(WRITTEN_QUESTIONS)


if __name__ == "__main__":
    _run_checks()
