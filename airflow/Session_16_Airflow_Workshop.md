# Session 16 Workshop — Airflow in Practice

Turn the S15 linear DAG into a production-shaped one, make it survive a blip, then break it on
purpose and diagnose it from the log.

Setup:

```bash
export AIRFLOW_HOME=/root/projects/airflow
export AIRFLOW__CORE__LOAD_EXAMPLES=False
# (Airflow already installed for S15; UI at http://localhost:8080 when standalone runs)
```

Reference: `Session_16_Airflow_Reference_Printable.html` and, to click through the states,
`Session_16_DAG_Explorer_Interactive.html`.

---

## Part 0 — Load the new data (do this first, ~20 min)

Your instructor shares six monthly SQL packs (2026-01 … 2026-06). Load them, then run the pipeline.

- [ ] In **DataGrip**, connect to the source Postgres: host `localhost`, port `5432`, database
      `adventureworks`. **Use a WRITE role — not `readonly_user`** (that user can't `INSERT`; loading
      will fail with *permission denied*).
- [ ] Open the six pack files and run each script against `adventureworks`
      (right-click the file → **Run '…sql'**, or open in a console and press **Execute script** ▶▶).
      Run them 07 → 12; each is one idempotent `BEGIN … COMMIT`.
- [ ] Sanity check: `SELECT count(*) FROM sales.salesorderheader WHERE salesorderid >= 9700000;`
      should be **1200** (6 packs × 200 orders).
- [ ] Trigger your pipeline DAG in Airflow and watch it go green (`meltano` extract → `dbt` silver →
      gold).
- [ ] Verify the six months landed and match the answer key (`tools/demo_data/packs/ANSWERS.md`):

      ```sql
      SELECT month_start, sum(order_count) AS orders,
             round(sum(product_revenue),2) AS product_revenue,
             round(sum(total_invoiced),2)  AS total_invoiced
      FROM gold.gld_sales_monthly_territory_channel
      WHERE month_start >= '2026-01-01'
      GROUP BY month_start ORDER BY month_start;   -- 200 orders/month; 2026-01 revenue 857,998.95
      ```

New data arriving on a schedule is exactly what an orchestrator is for — now let's make the DAG that
carries it production-grade.

## Part A — Fan-out / fan-in

Goal: silver builds once, the four gold **domains** build in parallel, a single gate tests them.

- [ ] Copy `adventureworks_pipeline.py` to `adventureworks_pipeline_parallel.py` and give it a new
      `dag_id`.
- [ ] Define the gold models grouped by domain (`sales`, `purchasing`, `production`, `hr`) — see the
      answer key for the full lists.
- [ ] Build one gold task per domain in a loop. Give each its own artifact dir so parallel dbt runs
      don't clash:
      `export DBT_TARGET_PATH=target/gold_<domain> && dbt run --select <that domain's models>`.
- [ ] Add a fan-in test task: `dbt test --select models/gold tests/gold`.
- [ ] Wire it up: `meltano_run >> dbt_build_silver >> gold_tasks >> dbt_test_gold`
      (where `gold_tasks` is the **list**). Confirm the graph:
      `task >> [list]` = fan-out, `[list] >> task` = fan-in.
- [ ] `airflow dags reserialize` then check the Graph view. The four gold tasks should sit side by
      side, all pointing into `dbt_test_gold`.

Verify one task without the scheduler:

```bash
airflow tasks test adventureworks_pipeline_parallel dbt_gold_hr        # should be green (PASS=2)
airflow tasks test adventureworks_pipeline_parallel dbt_test_gold      # the gate (PASS=46)
```

## Part B — Retries & backoff

- [ ] In `default_args`, add `retries=2`, `retry_delay=duration(minutes=1)`,
      `retry_exponential_backoff=True`, `max_retry_delay=duration(minutes=10)`.
- [ ] Give `meltano_run` heavier retries (`retries=4`, `retry_delay=30s`) — the extract is the
      transient-failure point.
- [ ] In one sentence each: which of these failures do retries FIX, and which do they NOT?
      (a) source Postgres restarts for 20s · (b) the ClickHouse host is misspelled ·
      (c) a dbt test finds a bad value.

## Part C — Break it, read the log, fix it (the main event)

Two broken DAGs are provided in `dags/buggy/`. Trigger each, then diagnose from the log.

### C1 — `buggy_pipeline_infra`

- [ ] Trigger it (`airflow dags trigger buggy_pipeline_infra`, or Run in the UI). Watch the states.
- [ ] Which task is the FIRST `failed`? Which are `upstream_failed`?
- [ ] Open the failed task's log. Copy the first ERROR line here: ____________________________
- [ ] Is it infra or data? transient or permanent? Did the retries help? Why / why not?
- [ ] Write the fix in one line, then (once fixed) Clear the task to rerun.

### C2 — `buggy_pipeline_data`

- [ ] Trigger it. This time the build is green but the test task fails.
- [ ] Which test failed, and what is the `diff`? ____________________________
- [ ] Is this a real revenue leak or a too-strict rule? How can you tell from the number?
- [ ] What's the fix — change the data, or change the rule? Do it, then Clear to rerun.

## Part D — Close the loop (checkpoint)

- [ ] Re-run your now **parallel + retry** `adventureworks_pipeline_parallel` and confirm the six
      months you loaded in Part 0 still reconcile end to end (Gantt shows the four gold tasks
      overlapping).
- [ ] Answer any remaining questions from `tools/demo_data/packs/ANSWERS.md`.
- [ ] If a transient blip happens mid-run, note whether retries carried the fresh data through.

## Homework

1. Diagnose and fix a second planted failure (or plant your own and swap with a partner).
2. Add an SLA (`sla=`) or a failure callback to one task.
3. Write a one-page **runbook** using the template on the printable:
   "DAG ___ failed at task ___ → log shows ___ → check ___ → fix ___ → Clear to rerun."
