# Session 14 Workshop - Build It From the Brief

You get the **context**; you write the **SQL**. Six advanced-gold models, each with a business
question, a grain, the silver tables to read, the definitions in plain English, and the number your
base measure must hit. No formulas are given - derive them.

Method for every model: write the grain as one sentence -> map columns to silver with `ref()` ->
choose `config` (engine, order_by, partition_by) -> `dbt run` -> write a grain test and a
reconciliation test -> `dbt test`. **Reconcile the BASE measure** (the plain sum the headline
measure is built from); you cannot reconcile a margin or an attainment percent directly.

Setup:

```bash
cd /root/projects/dbt_projects/sample_project
set -a && . /root/projects/.env && set +a
```

Reference while you work: `Session_14_Gold_Lineage_Interactive.html` (which silver feeds which gold)
and `Session_14_Silver_Reference_Printable.html` (the columns and types).

---

## 1. `gld_product_margin_yearly` — MARGIN

- **Question:** which products actually make money, not just sell?
- **Grain:** one row per (sales_year, product_id).
- **Silver:** order detail (revenue + quantity), order header (the year), product (the cost).
- **Definitions:** revenue is the realized line revenue. Cost is quantity times the product's
  standard cost. Margin is revenue minus cost; margin percent is margin over revenue.
- **Base reconciliation:** product revenue must equal the silver line revenue total — **$109,846,381**.
- **Watch for:** both sums must be on the same grain to subtract them. standard_cost is the *current
  catalog* cost, not the cost as of the sale (a point-in-time version would use cost history).
- **You should find:** Bikes are the revenue, Accessories are the margin percent.

## 2. `gld_routing_operation_cost_monthly` — VARIANCE

- **Question:** is the shop floor running to plan, by location and month?
- **Grain:** one row per (month_start, location_id), dated by when the operation actually finished.
- **Silver:** work order routing (one row per operation step).
- **Definitions:** actual cost and planned cost are both summed; variance is actual minus planned.
  Schedule variance is how many days the actual finish missed the scheduled finish.
- **Base reconciliation:** actual cost must equal the silver routing total — **$6,606,773**.
- **Watch for:** routing is the table Session 13 told you never to join — but here the *operation*
  is the grain, so there is no fan-out. Also: cost variance comes out 0 on every row (actual ==
  planned by construction). Keep it and say why; the schedule is the metric that moves.

## 3. `gld_inventory_movement_monthly` — SIGNED FLOW

- **Question:** what moved in and out of stock each month, by product?
- **Grain:** one row per (month_start, product_id), dated by the transaction.
- **Silver:** transaction history (+ product for labels).
- **Definitions:** the raw quantity is always positive, so direction comes from the transaction
  type. Work Order and Purchase Order are inflows; Sales Order is an outflow. Net movement is in
  minus out.
- **Base reconciliation:** inflow plus outflow must equal the silver quantity total — **7,514,683**.
- **Watch for:** put the sign in the aggregate (sum-if on the type), not on the number. Note the
  data only covers a recent window (~2024-07 to 2025-08).

## 4. `gld_sales_quota_attainment_yearly` — TARGET vs ACTUAL

- **Question:** did each rep beat their quota?
- **Grain:** one row per (sales_year, sales_person_id), reseller orders only.
- **Silver:** order header (actuals), sales person (the quota), person (the rep name).
- **Definitions:** actual revenue is the rep's reseller revenue. Quota is the rep's annual target.
  Attainment is actual over quota as a percent.
- **Base reconciliation:** actual revenue must equal the silver reseller subtotal.
- **Watch for:** use the quota *snapshot* on the sales-person row — the quota *history* table is on
  unshifted 2007-2010 dates and cannot be joined to 2022-2025 orders by year. You will see
  attainment of 147-1644%; explain it (the target is mis-scaled, not a bug).

## 5. `gld_promotion_effectiveness` — DISCOUNT DECOMPOSITION

- **Question:** which promotions moved volume, and what did the discount cost?
- **Grain:** one row per special_offer_id.
- **Silver:** order detail (+ the offer/product bridge for the offer's name and type).
- **Definitions:** list revenue is quantity times unit price; gross revenue is the realized line
  revenue; discount amount is quantity times unit price times the line's discount fraction.
- **Base reconciliation:** gross revenue must equal the silver line revenue total — **$109,846,381**
  (every line carries an offer; offer 1 is "no discount").
- **Watch for:** the offer bridge is one row per (offer, product) — collapse it in a CTE before
  joining so it cannot fan out the order lines.

## 6. `gld_customer_geography` — MULTI-HOP + FAN-OUT

- **Question:** where does our revenue come from, by country and state?
- **Grain:** one row per (country_region_code, state_province_id).
- **Silver:** order header (revenue) -> customer -> business entity address -> state province ->
  country region.
- **Definitions:** revenue is the order subtotal, rolled up to the customer's geography.
- **Base reconciliation:** revenue must equal the silver subtotal total — **$109,846,381** (bucket
  anything unmapped as Unknown so the total still ties).
- **Watch for two traps:** (a) the address table has ~5 rows per entity (Home / Main Office /
  Shipping) — collapse it to one address per entity before joining. (b) a reseller customer has
  BOTH a store id and a person id, and the geography is the *store's* address — map store-first.
  Mapping person-first sends ~73% of revenue to Unknown (the reconciliation test still passes, so
  you only catch this by *looking at the data*).

---

## Wrap-up

```bash
dbt build --select \
  gld_product_margin_yearly gld_routing_operation_cost_monthly gld_inventory_movement_monthly \
  gld_sales_quota_attainment_yearly gld_promotion_effectiveness gld_customer_geography
```

Target: `PASS=40 ERROR=0`. If a reconciliation fails, your base measure drifted — suspect a wrong
column (list value vs realized revenue), a dropped transaction type, a fan-out, or the wrong entity
before you touch a tolerance.

The full solutions are in `Session_14_Gold_Tables_dbt_Answer_Key.md` (instructor copy).

## Design challenge

Build one more "more than a sum" model from a brief you write yourself: point-in-time margin
(product cost history), BOM component demand (bill of materials), or customer recency. State the
technique, the grain, one grain test, one reconciliation test, and the honest-metric risk.
