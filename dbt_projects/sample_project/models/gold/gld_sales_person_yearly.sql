{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='sales_year',
        order_by='(sales_year, sales_person_id)'
    )
}}

-- Gold: yearly sales-person (reseller channel) performance.
-- Grain: one row per (sales_year, sales_person_id).
--
-- Only reseller orders carry a sales_person_id; online orders (NULL rep) are
-- excluded by design. This table answers rep-performance and quota questions.
--   product_revenue = sum(header.subtotal)
--   total_invoiced  = sum(header.total_due)
-- Reconciles to silver header total_due WHERE sales_person_id IS NOT NULL.
--
-- IMPORTANT: slv_person_person is NOT one row per person (it fans out on phone
-- and contact rows), so the name lookup is collapsed to one row per person_id
-- in a CTE before joining. Joining it directly would multiply revenue.

WITH rep_name AS (
    SELECT
        person_id,
        any(first_name) AS first_name,
        any(last_name)  AS last_name
    FROM {{ ref('slv_person_person') }}
    GROUP BY person_id
)

SELECT
    toYear(assumeNotNull(h.order_date))                  AS sales_year,
    assumeNotNull(h.sales_person_id)                     AS sales_person_id,
    coalesce(trim(concat(ifNull(rn.first_name, ''), ' ', ifNull(rn.last_name, ''))), 'Unknown')
                                                         AS sales_person_name,
    any(ifNull(sp.territory_id, 0))                      AS assigned_territory_id,
    round(any(ifNull(sp.sales_quota, 0)), 2)             AS sales_quota,
    round(any(ifNull(sp.commission_percent, 0)), 4)      AS commission_percent,

    count()                                              AS order_count,
    uniqExact(h.customer_id)                             AS customer_count,
    uniqExact(ifNull(h.territory_id, 0))                 AS territories_sold_into,

    sum(ifNull(h.subtotal, 0))                           AS product_revenue,
    sum(ifNull(h.total_due, 0))                          AS total_invoiced,
    round(avg(ifNull(h.total_due, 0)), 2)                AS avg_order_value,
    min(toDate(assumeNotNull(h.order_date)))             AS first_order_date_in_year,
    max(toDate(assumeNotNull(h.order_date)))             AS last_order_date_in_year
FROM {{ ref('slv_sales_sales_order_header') }} AS h
LEFT JOIN {{ ref('slv_sales_sales_person') }} AS sp
    ON h.sales_person_id = sp.sales_person_id
LEFT JOIN rep_name AS rn
    ON h.sales_person_id = rn.person_id
WHERE h.order_date IS NOT NULL
  AND h.sales_person_id IS NOT NULL
GROUP BY
    sales_year,
    sales_person_id,
    sales_person_name
