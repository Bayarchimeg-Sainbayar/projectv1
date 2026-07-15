{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='toYYYYMM(month_start)',
        order_by='(month_start, territory_group, territory_id)'
    )
}}

-- Gold: monthly order-fulfillment health by territory.
-- Grain: one row per (month_start, territory_id).
--
-- Operations view, not a revenue view. Built from header dates only.
--   ship_lag_days     = ship_date - order_date
--   promised_lead_days = due_date - order_date
--   on_time           = ship_date <= due_date
--
-- Data note: in this AdventureWorks-derived dataset every order ships on or
-- before its due date, so on_time_rate_pct is 100. The column is kept so the
-- metric and its validation are taught explicitly, not assumed.

SELECT
    toStartOfMonth(toDate(assumeNotNull(h.order_date)))  AS month_start,
    toYear(assumeNotNull(h.order_date))                  AS sales_year,
    toMonth(assumeNotNull(h.order_date))                 AS sales_month,

    ifNull(h.territory_id, 0)                            AS territory_id,
    coalesce(t.territory_name, 'Unknown')                AS territory_name,
    coalesce(t.territory_group, 'Unknown')               AS territory_group,

    count()                                              AS order_count,
    countIf(h.ship_date IS NOT NULL)                     AS orders_shipped,
    round(avg(dateDiff('day', toDate(assumeNotNull(h.order_date)), toDate(assumeNotNull(h.ship_date)))), 2)
                                                         AS avg_ship_lag_days,
    round(median(dateDiff('day', toDate(assumeNotNull(h.order_date)), toDate(assumeNotNull(h.ship_date)))), 1)
                                                         AS median_ship_lag_days,
    max(dateDiff('day', toDate(assumeNotNull(h.order_date)), toDate(assumeNotNull(h.ship_date))))
                                                         AS max_ship_lag_days,
    round(avg(dateDiff('day', toDate(assumeNotNull(h.order_date)), toDate(assumeNotNull(h.due_date)))), 2)
                                                         AS avg_promised_lead_days,
    countIf(h.ship_date <= h.due_date)                   AS on_time_order_count,
    round(countIf(h.ship_date <= h.due_date) / count() * 100, 1) AS on_time_rate_pct
FROM {{ ref('slv_sales_sales_order_header') }} AS h
LEFT JOIN {{ ref('slv_sales_sales_territory') }} AS t
    ON h.territory_id = t.territory_id
WHERE h.order_date IS NOT NULL
GROUP BY
    month_start,
    sales_year,
    sales_month,
    territory_id,
    territory_name,
    territory_group
