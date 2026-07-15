"""
adventureworks_pipeline_parallel — the Session 16 DAG.

Session 15 gave us one linear chain:

    meltano_run  ->  dbt_build_silver  ->  dbt_build_gold

Session 16 evolves it into a DAG that behaves like a production pipeline:

    meltano_run  ->  dbt_build_silver  ->  [ dbt_gold_sales      ]
                                           [ dbt_gold_purchasing ]  ->  dbt_test_gold
                                           [ dbt_gold_production ]
                                           [ dbt_gold_hr         ]

What changed, and why:
  * FAN-OUT / FAN-IN — silver builds once, then the four gold DOMAINS build in
    parallel (they don't depend on each other), then a single dbt_test_gold gate
    fans them back in. The graph now says "test gold only after ALL domains built".
  * RETRIES + EXPONENTIAL BACKOFF — the extract (meltano_run) is the realistic
    transient-failure point (network, source DB blip), so it retries hardest.
  * on_failure_callback — writes a runbook line to the task log the moment a task
    fails, and (optionally) pings Slack / email if those are configured.

Airflow 3.x specifics (unchanged from S15):
  from airflow.sdk import DAG                         # Task SDK
  BashOperator from airflow.providers.standard        # operators moved out of core
  schedule=  (not schedule_interval=),  catchup=False

Parallelism note: this repo runs the LocalExecutor, so the four gold tasks run
CONCURRENTLY (visible as overlapping bars in the Grid/Gantt view). With the
SequentialExecutor (older SQLite setups) the graph is still parallel but the
tasks execute one at a time.
"""

from __future__ import annotations

import logging
import os

import pendulum
from airflow.sdk import DAG
from airflow.providers.standard.operators.bash import BashOperator

PROJECT_ROOT = "/root/projects"
MELTANO_DIR = f"{PROJECT_ROOT}/meltano_projects/my_pipeline"
DBT_DIR = f"{PROJECT_ROOT}/dbt_projects/sample_project"
LOAD_ENV = f"set -a && . {PROJECT_ROOT}/.env && set +a"

# Gold models grouped by business domain. Explicit lists make the per-domain
# `dbt run --select ...` obvious in the logs (tags would also work).
GOLD_DOMAINS = {
    "sales": (
        "gld_sales_monthly_territory_channel gld_product_sales_yearly "
        "gld_customer_yearly gld_sales_person_yearly gld_category_sales_monthly "
        "gld_order_fulfillment_monthly gld_product_margin_yearly "
        "gld_sales_quota_attainment_yearly gld_promotion_effectiveness "
        "gld_customer_geography"
    ),
    "purchasing": "gld_procurement_monthly_vendor gld_vendor_performance_yearly",
    "production": (
        "gld_work_order_production_monthly gld_inventory_by_location "
        "gld_routing_operation_cost_monthly gld_inventory_movement_monthly"
    ),
    "hr": "gld_headcount_by_department gld_employee_pay_current",
}


def alert_on_failure(context) -> None:
    """on_failure_callback: log a runbook line, and optionally notify Slack/email.

    Kept dependency-free and guarded so it never fails the run itself. Slack fires
    only if SLACK_WEBHOOK_URL is set; email is wired via default_args (needs SMTP).
    """
    ti = context.get("task_instance")
    log = logging.getLogger("airflow.task")
    msg = (
        "[RUNBOOK] TASK FAILED "
        f"dag={getattr(ti, 'dag_id', '?')} task={getattr(ti, 'task_id', '?')} "
        f"run={context.get('run_id', '?')} try={getattr(ti, 'try_number', '?')} "
        "-> open this task's log, find the FIRST line containing ERROR/Traceback, "
        "name the root cause (infra vs data), fix it, then Clear the task to rerun."
    )
    log.error(msg)

    webhook = os.environ.get("SLACK_WEBHOOK_URL")
    if webhook:
        try:
            import json
            import urllib.request

            req = urllib.request.Request(
                webhook,
                data=json.dumps({"text": msg}).encode(),
                headers={"Content-Type": "application/json"},
            )
            urllib.request.urlopen(req, timeout=5)  # noqa: S310
        except Exception as exc:  # never let alerting break the run
            log.warning("Slack notify failed (non-fatal): %s", exc)


with DAG(
    dag_id="adventureworks_pipeline_parallel",
    description="S16: parallel per-domain gold + retries/backoff + failure callback.",
    start_date=pendulum.datetime(2026, 6, 1, tz="UTC"),
    schedule="@daily",
    catchup=False,
    default_args={
        "owner": "data-eng",
        # every task retries twice with growing delay; the callback fires on the
        # FINAL failure (after retries are exhausted).
        "retries": 2,
        "retry_delay": pendulum.duration(minutes=1),
        "retry_exponential_backoff": True,
        "max_retry_delay": pendulum.duration(minutes=10),
        "on_failure_callback": alert_on_failure,
        # Email path (enable by configuring [smtp] in airflow.cfg, then uncomment):
        # "email": ["data-eng-oncall@example.com"],
        # "email_on_failure": True,
    },
    tags=["session16", "adventureworks", "parallel"],
):
    meltano_run = BashOperator(
        task_id="meltano_run",
        # The extract is the transient-failure point -> retry harder and faster.
        retries=4,
        retry_delay=pendulum.duration(seconds=30),
        retry_exponential_backoff=True,
        max_retry_delay=pendulum.duration(minutes=10),
        bash_command=f"cd {MELTANO_DIR} && {LOAD_ENV} && meltano run postgres-to-clickhouse",
    )

    dbt_build_silver = BashOperator(
        task_id="dbt_build_silver",
        bash_command=(
            f"cd {DBT_DIR} && {LOAD_ENV} && "
            "export DBT_TARGET_PATH=target/silver && "
            "dbt build --select models/silver"
        ),
    )

    # FAN-OUT: one gold task per domain, each with an isolated artifact dir so the
    # parallel dbt processes don't clash on target/run_results.json.
    gold_tasks = []
    for domain, models in GOLD_DOMAINS.items():
        gold_tasks.append(
            BashOperator(
                task_id=f"dbt_gold_{domain}",
                bash_command=(
                    f"cd {DBT_DIR} && {LOAD_ENV} && "
                    f"export DBT_TARGET_PATH=target/gold_{domain} && "
                    f"dbt run --select {models}"
                ),
            )
        )

    # FAN-IN: a single test gate that runs only after every domain built.
    dbt_test_gold = BashOperator(
        task_id="dbt_test_gold",
        bash_command=(
            f"cd {DBT_DIR} && {LOAD_ENV} && "
            "dbt test --select models/gold tests/gold"
        ),
    )

    meltano_run >> dbt_build_silver >> gold_tasks >> dbt_test_gold
