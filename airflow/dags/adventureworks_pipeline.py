"""
adventureworks_pipeline — the real Session 15 DAG.

This is the whole class project, finally on a schedule and under one roof:

    meltano_run  ->  dbt_build_silver  ->  dbt_build_gold

  1. meltano_run        extract Postgres -> load ClickHouse (the existing
                        `postgres-to-clickhouse` Meltano job)
  2. dbt_build_silver   build + test the silver layer
  3. dbt_build_gold     build + test the gold layer (models + reconciliation tests)

These are the exact commands students have run by hand in Sessions 7-14. Airflow
does not replace them — it *runs them in order, on a schedule, with logs and
retries you can see*. That is the entire point of an orchestrator.

KEPT DELIBERATELY SIMPLE for Session 15:
  - one linear chain (no parallelism yet)
  - no retries yet
Parallel per-domain builds and retry/backoff are Session 16. The TODO markers
below point at exactly what S16 will change.

Airflow 3.0 specifics:
  - from airflow.sdk import DAG            (Task SDK, new in 3.0)
  - BashOperator from providers.standard   (operators moved out of core in 3.0)
  - schedule=  (not schedule_interval=),  catchup defaults to False
"""

from __future__ import annotations

import pendulum
from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

# Absolute paths so the DAG works no matter where the scheduler runs it from.
PROJECT_ROOT = "/root/projects"
MELTANO_DIR = f"{PROJECT_ROOT}/meltano_projects/my_pipeline"
DBT_DIR = f"{PROJECT_ROOT}/dbt_projects/sample_project"

# Every task loads the same ClickHouse / Postgres credentials the students load
# by hand: `set -a && . /root/projects/.env && set +a`.
LOAD_ENV = f"set -a && . {PROJECT_ROOT}/.env && set +a"

with DAG(
    dag_id="adventureworks_pipeline",
    description="Postgres -> Meltano -> ClickHouse -> dbt (silver -> gold), nightly.",
    start_date=pendulum.datetime(2026, 6, 1, tz="UTC"),
    schedule="@daily",
    catchup=False,
    # default_args apply to every task. In S16 we add retries/retry_delay here.
    default_args={
        "owner": "data-eng",
        # "retries": 2,                       # <-- Session 16
        # "retry_delay": pendulum.duration(minutes=2),
    },
    tags=["session15", "adventureworks", "pipeline"],
):
    meltano_run = BashOperator(
        task_id="meltano_run",
        bash_command=(
            f"cd {MELTANO_DIR} && {LOAD_ENV} && "
            "meltano run postgres-to-clickhouse"
        ),
    )

    dbt_build_silver = BashOperator(
        task_id="dbt_build_silver",
        bash_command=(
            f"cd {DBT_DIR} && {LOAD_ENV} && "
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

    # The dependency chain. This is the line cron could never express:
    # "only build gold if silver succeeded; only build silver if the load succeeded."
    meltano_run >> dbt_build_silver >> dbt_build_gold
