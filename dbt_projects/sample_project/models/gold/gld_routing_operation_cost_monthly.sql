{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='toYYYYMM(month_start)',
        order_by='(month_start, location_id)'
    )
}}


SELECT
    toStartOfMonth(toDate(assumeNotNull(r.actual_end_date)))  AS month_start,
    toYear(assumeNotNull(r.actual_end_date))                  AS production_year,
    toMonth(assumeNotNull(r.actual_end_date))                 AS production_month,
    ifNull(r.location_id, 0)                             AS location_id,
    coalesce(r.location_name, 'Unknown')                 AS location_name,

    count()                                              AS operation_count,
    uniqExact(r.work_order_id)                            AS work_order_count,
    round(sum(ifNull(r.planned_cost, 0)), 2)             AS planned_cost,
    round(sum(ifNull(r.actual_cost, 0)), 2)              AS actual_cost,
    round(sum(ifNull(r.actual_cost, 0)) - sum(ifNull(r.planned_cost, 0)), 2)
                                                         AS cost_variance,
    round(sum(ifNull(r.actual_resource_hours, 0)), 1)    AS total_resource_hours,
    round(avg(dateDiff('day', toDate(r.scheduled_end_date), toDate(r.actual_end_date))), 2)
                                                         AS avg_schedule_variance_days,
    round(countIf(r.actual_end_date <= r.scheduled_end_date) / count() * 100, 1)
                                                         AS on_schedule_rate_pct
FROM {{ ref('slv_production_work_order_routing') }} AS r
WHERE r.actual_end_date IS NOT NULL
GROUP BY
    month_start,
    production_year,
    production_month,
    location_id,
    location_name