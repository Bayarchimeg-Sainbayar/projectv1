{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='sales_year',
        order_by='(sales_year, customer_id)'
    )
}}

-- Gold: yearly customer lifecycle.
-- Grain: one row per (sales_year, customer_id).
--
-- Supports retention and revenue-concentration questions.
--   is_new_customer_year       = 1 in the customer's first ordering year
--   is_returning_customer_year = 1 in any later year
--   product_revenue            = sum(header.subtotal)
--   total_invoiced             = sum(header.total_due)

WITH first_orders AS (
    SELECT
        assumeNotNull(customer_id)                       AS customer_id,
        min(toDate(assumeNotNull(order_date)))           AS first_order_date,
        min(toYear(assumeNotNull(order_date)))           AS first_order_year
    FROM {{ ref('slv_sales_sales_order_header') }}
    WHERE order_date IS NOT NULL
      AND customer_id IS NOT NULL
    GROUP BY customer_id
)

SELECT
    toYear(assumeNotNull(h.order_date))                  AS sales_year,
    assumeNotNull(h.customer_id)                         AS customer_id,
    f.first_order_date                                   AS first_order_date,
    if(toYear(assumeNotNull(h.order_date)) = f.first_order_year, 1, 0) AS is_new_customer_year,
    if(toYear(assumeNotNull(h.order_date)) > f.first_order_year, 1, 0) AS is_returning_customer_year,

    count()                                              AS order_count,
    countIf(ifNull(h.is_online_order, false))            AS online_order_count,
    countIf(NOT ifNull(h.is_online_order, false))        AS reseller_order_count,
    uniqExact(ifNull(h.territory_id, 0))                 AS territories_ordered_from,

    sum(ifNull(h.subtotal, 0))                           AS product_revenue,
    sum(ifNull(h.total_due, 0))                          AS total_invoiced,
    round(avg(ifNull(h.total_due, 0)), 2)                AS avg_order_value,
    min(toDate(assumeNotNull(h.order_date)))             AS first_order_date_in_year,
    max(toDate(assumeNotNull(h.order_date)))             AS last_order_date_in_year
FROM {{ ref('slv_sales_sales_order_header') }} AS h
JOIN first_orders AS f
    ON h.customer_id = f.customer_id
WHERE h.order_date IS NOT NULL
  AND h.customer_id IS NOT NULL
GROUP BY
    sales_year,
    customer_id,
    first_order_date,
    is_new_customer_year,
    is_returning_customer_year
