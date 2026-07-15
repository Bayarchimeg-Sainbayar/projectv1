"""
hello_airflow — your first Airflow 3.0 DAG (Session 15 warm-up).

Goal of this file: learn the *mechanics* of the UI before we touch the real
pipeline. Two trivial tasks, one dependency. Trigger it, watch it go green,
open a task's log. That's it.

Airflow 3.0 notes (different from the 2.x tutorials online):
  - DAGs are authored with the Task SDK:      from airflow.sdk import DAG
  - Operators live in providers now:          from airflow.providers.standard...
  - The schedule argument is `schedule=`       (NOT the old `schedule_interval=`)
  - `catchup` defaults to False in 3.0; we still set it explicitly to be clear.
"""

from __future__ import annotations

import pendulum
from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

with DAG(
    dag_id="hello_airflow",
    description="Session 15 warm-up: learn the UI on a trivial DAG.",
    start_date=pendulum.datetime(2026, 6, 1, tz="UTC"),
    schedule="@daily",     # run once a day; "None" = manual-only
    catchup=False,         # do not backfill every day since start_date
    tags=["session15", "warmup"],
):
    say_hello = BashOperator(
        task_id="say_hello",
        bash_command="echo 'Hello from Airflow 3.0 — this task ran at {{ ts }}'",
    )

    say_done = BashOperator(
        task_id="say_done",
        bash_command="echo 'second task: the first one finished before me'",
    )

    # The dependency. say_done only starts after say_hello succeeds.
    say_hello >> say_done
