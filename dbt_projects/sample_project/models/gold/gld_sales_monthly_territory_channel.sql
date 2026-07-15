{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='toYYYYMM(month_start)',
        order_by='(month_start, territory_group, territory_id, channel)'
    )
}}

-- Gold: monthly sales by territory and channel.
-- Grain: one row per (month_start, territory_id, channel).
--
-- Business definitions:
--   product_revenue = sum(header.subtotal), before tax and freight
--   total_invoiced  = sum(header.total_due), including tax and freight
--   channel         = Online when is_online_order = true, otherwise Reseller

SELECT
    toStartOfMonth(toDate(assumeNotNull(h.order_date)))  AS month_start,
    toYear(assumeNotNull(h.order_date))                  AS sales_year,
    toMonth(assumeNotNull(h.order_date))                 AS sales_month,
    if(ifNull(h.is_online_order, false), 'Online', 'Reseller') AS channel,

    ifNull(h.territory_id, 0)                            AS territory_id,
    coalesce(t.territory_name, 'Unknown')                AS territory_name,
    coalesce(t.country_region_code, 'Unknown')           AS country_region_code,
    coalesce(t.territory_group, 'Unknown')               AS territory_group,

    count()                                              AS order_count,
    uniqExact(h.customer_id)                             AS customer_count,
    countIf(h.sales_person_id IS NULL)                   AS orders_without_sales_person,

    sum(ifNull(h.subtotal, 0))                           AS product_revenue,
    sum(ifNull(h.tax_amount, 0))                         AS tax_amount,
    sum(ifNull(h.freight, 0))                            AS freight_amount,
    sum(ifNull(h.total_due, 0))                          AS total_invoiced,

    round(avg(ifNull(h.total_due, 0)), 2)                AS avg_order_value,
    round(median(ifNull(h.total_due, 0)), 2)             AS median_order_value
FROM {{ ref('slv_sales_sales_order_header') }} AS h
LEFT JOIN {{ ref('slv_sales_sales_territory') }} AS t
    ON h.territory_id = t.territory_id
WHERE h.order_date IS NOT NULL
GROUP BY
    month_start,
    sales_year,
    sales_month,
    channel,
    territory_id,
    territory_name,
    country_region_code,
    territory_group
