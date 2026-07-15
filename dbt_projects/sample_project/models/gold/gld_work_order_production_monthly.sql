{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='production_year',
        order_by='(production_year, product_id)'
    )
}}

-- Gold: monthly manufacturing output by product (shop-floor view).
-- Grain: one row per (month_start, product_id), keyed on work-order start_date.
--
--   units_ordered  = sum(order_quantity)    (planned build size)
--   units_stocked  = sum(stocked_quantity)  (good units sent to inventory)
--   units_scrapped = sum(scrapped_quantity)
--   scrap_rate_pct = scrapped / ordered * 100
-- Reconciles to silver work_order scrapped_quantity.
--
-- FAN-OUT WARNING: do NOT join slv_production_work_order_routing here. Routing
-- has ~3 operation rows per work order, so joining it would roughly triple
-- every quantity. Build quantities live on the work order; routing is a
-- different grain (one row per operation step) and belongs in its own model.

SELECT
    toStartOfMonth(toDate(assumeNotNull(wo.start_date)))  AS month_start,
    toYear(assumeNotNull(wo.start_date))                  AS production_year,
    toMonth(assumeNotNull(wo.start_date))                 AS production_month,

    assumeNotNull(wo.product_id)                          AS product_id,
    coalesce(p.product_name, 'Unknown')                   AS product_name,
    coalesce(p.category_name, 'Uncategorized')            AS category_name,
    coalesce(p.subcategory_name, 'Uncategorized')         AS subcategory_name,
    if(p.is_manufactured, 1, 0)                           AS is_manufactured,

    count()                                               AS work_order_count,
    countIf(wo.is_complete)                               AS completed_work_orders,
    sum(ifNull(wo.order_quantity, 0))                     AS units_ordered,
    sum(ifNull(wo.stocked_quantity, 0))                   AS units_stocked,
    sum(ifNull(wo.scrapped_quantity, 0))                  AS units_scrapped,
    round(sum(ifNull(wo.scrapped_quantity, 0)) / nullIf(sum(ifNull(wo.order_quantity, 0)), 0) * 100, 3)
                                                          AS scrap_rate_pct,
    countIf(ifNull(wo.scrapped_quantity, 0) > 0)          AS work_orders_with_scrap,
    round(avg(dateDiff('day', toDate(wo.start_date), toDate(wo.end_date))), 2)
                                                          AS avg_build_days
FROM {{ ref('slv_production_work_order') }} AS wo
LEFT JOIN {{ ref('slv_production_product') }} AS p
    ON wo.product_id = p.product_id
WHERE wo.start_date IS NOT NULL
GROUP BY
    month_start,
    production_year,
    production_month,
    product_id,
    product_name,
    category_name,
    subcategory_name,
    is_manufactured
