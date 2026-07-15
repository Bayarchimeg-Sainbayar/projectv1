"""
buggy_pipeline_data — Session 16 debugging exercise (DATA failure).

A deliberately broken copy of the pipeline. Trigger it, watch it fail, then read
the log and name the root cause. This one is a DATA / test failure.

Symptom you will see: `dbt_build_gold` succeeds (the gold tables build fine), but
the `dbt_test_gold` gate FAILS. The log shows a failing test
(`assert_margin_zero_tolerance`) with a small non-zero `diff` — the gold revenue
does not tie to silver to the cent.

What is actually wrong: this exercise runs an extra, ZERO-tolerance reconciliation
test (`tests/buggy`) that the real pipeline never runs. It fails by a few dollars
because the money columns are Float32. The on-call question: is this a real
revenue leak, or a tolerance that is too strict? (Answer in BUGGY_EXERCISE.md.)

Runbook (the fix): failed at `dbt_test_gold` -> log names the test -> run the
test's compiled SQL to see the diff -> decide data-vs-rule -> for Float32 rounding,
widen the tolerance (the real tests use 25.0), then Clear the task to rerun.

Not scheduled (schedule=None): manual trigger only. It reads the LIVE gold, so it
does not modify anything.
"""

from __future__ import annotations

import logging

import pendulum
from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

PROJECT_ROOT = "/root/projects"
DBT_DIR = f"{PROJECT_ROOT}/dbt_projects/sample_project"
LOAD_ENV = f"set -a && . {PROJECT_ROOT}/.env && set +a"


def alert_on_failure(context) -> None:
    ti = context.get("task_instance")
    logging.getLogger("airflow.task").error(
        "[RUNBOOK] TASK FAILED dag=%s task=%s try=%s -> read the log, find the failing "
        "test and its diff, name data-vs-rule, fix, then Clear the task to rerun.",
        getattr(ti, "dag_id", "?"), getattr(ti, "task_id", "?"), getattr(ti, "try_number", "?"),
    )


with DAG(
    dag_id="buggy_pipeline_data",
    description="S16 debug exercise: a DATA failure (a dbt test does not pass).",
    start_date=pendulum.datetime(2026, 6, 1, tz="UTC"),
    schedule=None,
    catchup=False,
    default_args={
        "owner": "data-eng",
        "retries": 1,
        "retry_delay": pendulum.duration(seconds=10),
        "on_failure_callback": alert_on_failure,
    },
    tags=["session16", "buggy", "data"],
):
    dbt_build_gold = BashOperator(
        task_id="dbt_build_gold",
        bash_command=(
            f"cd {DBT_DIR} && {LOAD_ENV} && "
            "dbt run --select gld_product_margin_yearly gld_procurement_monthly_vendor"
        ),
    )

    # The gate that fails: a zero-tolerance reconciliation test in tests/buggy.
    dbt_test_gold = BashOperator(
        task_id="dbt_test_gold",
        bash_command=(
            f"cd {DBT_DIR} && {LOAD_ENV} && "
            "dbt test --select tests/buggy"
        ),
    )

    dbt_build_gold >> dbt_test_gold
