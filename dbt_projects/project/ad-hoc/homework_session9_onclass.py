"""
Session 9 — Homework (Data Quality & Testing)

Part A (offline, no DB): written design questions — answer in the comments at the bottom.
Part B (needs the VPS .env + ClickHouse): extend the notebook's checks.

Submit:
  1. Your written answers to Part A (in this file).
  2. Your edited Session 9 notebook with the Part B checks added.

Run:  python homework_session9.py    # just prints guidance; the real work is above
"""

# =========================================================================
# Part A — written answers (offline)
# Fill in your answers as comments under each question.
# =========================================================================
#
# A1. Give ONE check that belongs at BRONZE and ONE that belongs at SILVER.
#     Explain in 1-2 sentences each WHY it lives at that layer.
#     >>> your answer:
#
#
# A2. The audit table (gold.quality_results) APPENDS every run instead of
#     overwriting. Why is an append-only quality history more useful than a
#     single latest snapshot?
#     >>> your answer:
#
#
# A3. A rejected row is QUARANTINED, not deleted. What can you do tomorrow
#     with a quarantined row that you could NOT do if you had dropped it?
#     >>> your answer:
#
#
# =========================================================================
# Part B — extend the notebook (needs the warehouse)
# Implement these in a copy of Session_9_Data_Quality_And_Testing.ipynb.
# =========================================================================
#
# B1. Add a NEW silver check: postal_code must be non-null for US rows
#     (country == "United States"). Tag it dimension="completeness" and log
#     it to gold.quality_results.
#
# B2. Add a consistency GATE rule: ytd_purchases must be <= a sane upper
#     bound (pick a number and justify it in a comment). Quarantine rows
#     that exceed it, alongside the existing gate rules.
#
# B3. Re-run the notebook twice, then write a ClickHouse query against
#     gold.quality_results that returns, per check_name, how n_failed
#     changed between the two most recent runs.


if __name__ == "__main__":
    print("Part A = written answers in this file. Part B = edit the Session 9 notebook.")
    print("See the comments above for the three tasks in each part.")
