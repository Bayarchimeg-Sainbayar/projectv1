{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='sales_year',
        order_by='(sales_year, sales_person_id)'
    )
}}

-- Gold: yearly sales-rep quota attainment (target vs actual).
-- Grain: one row per (sales_year, sales_person_id), reseller orders only.
--
-- The new idea is TARGET vs ACTUAL: a measure is compared to a goal, not just
-- summed.
--   actual_revenue = sum(header.subtotal)          (reconciles to silver)
--   sales_quota    = the rep's annual quota
--   attainment_pct = actual_revenue / sales_quota * 100
--
-- Quota-source caveat: slv_sales_person_quota_history carries UNSHIFTED
-- 2007-2010 dates, so it cannot be joined to 2022-2025 orders by year. We use
-- the current sales_quota snapshot on slv_sales_person as the annual target.
--
-- Reps with no quota on file get sales_quota = 0, attainment_pct = NULL, and
-- met_quota = 0 (you cannot attain a target that does not exist).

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
    round(any(ifNull(sp.sales_quota, 0)), 2)             AS sales_quota,

    count()                                              AS order_count,
    uniqExact(h.customer_id)                             AS customer_count,
    round(sum(ifNull(h.subtotal, 0)), 2)                 AS actual_revenue,
    round(sum(ifNull(h.subtotal, 0)) - any(ifNull(sp.sales_quota, 0)), 2)
                                                         AS quota_gap,
    round(sum(ifNull(h.subtotal, 0)) / nullIf(any(ifNull(sp.sales_quota, 0)), 0) * 100, 1)
                                                         AS attainment_pct,
    if(sum(ifNull(h.subtotal, 0)) >= any(ifNull(sp.sales_quota, 0))
       AND any(ifNull(sp.sales_quota, 0)) > 0, 1, 0)     AS met_quota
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
