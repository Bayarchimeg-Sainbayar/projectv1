"""
buggy_pipeline_infra — Session 16 debugging exercise (INFRA failure).

A deliberately broken copy of the pipeline. Trigger it, watch it fail, then read
the log and name the root cause. This one is an INFRASTRUCTURE failure.

Symptom you will see: `dbt_build_silver` retries twice and then fails; the log
shows a ClickHouse HTTP connection error (host cannot be resolved / connection
refused). Downstream `dbt_build_gold` is skipped (upstream_failed).

What is actually wrong: the task points dbt at a ClickHouse host that does not
exist (`TARGET_CLICKHOUSE_HOST` is overridden to a bogus value AFTER `.env` is
loaded). Retries do not help — a wrong host is a PERMANENT failure, not a
transient one. That contrast is the lesson.

Runbook (the fix): the DAG failed at `dbt_build_silver` -> log says "connection"
/ host lookup -> check ClickHouse reachability and the host env var -> remove the
bogus `export TARGET_CLICKHOUSE_HOST=...` (or start ClickHouse) -> Clear the task
to rerun. See buggy/BUGGY_EXERCISE.md.

Not scheduled (schedule=None): manual trigger only.
"""

from __future__ import annotations

import logging

import pendulum
from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

PROJECT_ROOT = "/root/projects"
DBT_DIR = f"{PROJECT_ROOT}/dbt_projects/sample_project"
LOAD_ENV = f"set -a && . {PROJECT_ROOT}/.env && set +a"
BAD_HOST = "localhost"  


def alert_on_failure(context) -> None:
    ti = context.get("task_instance")
    logging.getLogger("airflow.task").error(
        "[RUNBOOK] TASK FAILED dag=%s task=%s try=%s -> read the log, find the first "
        "ERROR, name infra-vs-data, fix, then Clear the task to rerun.",
        getattr(ti, "dag_id", "?"), getattr(ti, "task_id", "?"), getattr(ti, "try_number", "?"),
    )


with DAG(
    dag_id="buggy_pipeline_infra",
    description="S16 debug exercise: an INFRA failure (ClickHouse unreachable).",
    start_date=pendulum.datetime(2026, 6, 1, tz="UTC"),
    schedule=None,
    catchup=False,
    default_args={
        "owner": "data-eng",
        "retries": 2,
        "retry_delay": pendulum.duration(seconds=15),
        "retry_exponential_backoff": True,
        "on_failure_callback": alert_on_failure,
    },
    tags=["session16", "buggy", "infra"],
):
    dbt_build_silver = BashOperator(
        task_id="dbt_build_silver",
        bash_command=(
            f"cd {DBT_DIR} && {LOAD_ENV} && "
            f"export TARGET_CLICKHOUSE_HOST={BAD_HOST} && "
            "dbt build --select models/silver"
        ),
    )

    dbt_build_gold = BashOperator(
        task_id="dbt_build_gold",
        bash_command=(
            f"cd {DBT_DIR} && {LOAD_ENV} && "
            "dbt build --select models/gold tests/gold"
        ),
    )

    dbt_build_silver >> dbt_build_gold
