{{
    config(
        materialized='table',
        partition_by='toYYYYMM(month_start)',
        order_by='(month_start, category_name, subcategory_name)'
    )
}}

-- Gold: monthly product-category sales (merchandising view).
-- Grain: one row per (month_start, category_name, subcategory_name).
--
-- Product-grain money, so revenue uses detail.line_total.
--   product_revenue = sum(detail.line_total)
-- Reconciles to the silver detail line_total grand total.

SELECT
    toStartOfMonth(toDate(assumeNotNull(h.order_date)))  AS month_start,
    toYear(assumeNotNull(h.order_date))                  AS sales_year,
    toMonth(assumeNotNull(h.order_date))                 AS sales_month,
    coalesce(p.category_name, 'Uncategorized')           AS category_name,
    coalesce(p.subcategory_name, 'Uncategorized')        AS subcategory_name,

    count()                                              AS order_line_count,
    uniqExact(d.sales_order_id)                          AS distinct_orders,
    uniqExact(d.product_id)                              AS distinct_products_sold,
    sum(ifNull(d.order_quantity, 0))                     AS units_sold,
    round(sum(ifNull(d.line_total, 0)), 2)               AS product_revenue,
    round(sum(ifNull(d.line_total, 0)) / nullIf(sum(ifNull(d.order_quantity, 0)), 0), 2)
                                                         AS realized_unit_price
FROM {{ ref('slv_sales_sales_order_detail') }} AS d
JOIN {{ ref('slv_sales_sales_order_header') }} AS h
    ON d.sales_order_id = h.sales_order_id
LEFT JOIN {{ ref('slv_production_product') }} AS p
    ON d.product_id = p.product_id
WHERE h.order_date IS NOT NULL
GROUP BY
    month_start,
    sales_year,
    sales_month,
    category_name,
    subcategory_name
