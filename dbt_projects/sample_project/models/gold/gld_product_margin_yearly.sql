{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='sales_year',
        order_by='(sales_year, product_id)'
    )
}}

-- Gold: yearly product margin (profitability view).
-- Grain: one row per (sales_year, product_id).
--
-- The first Session 14 table that needs more than a sum: it subtracts a COST
-- basis from revenue to expose margin.
--   product_revenue  = sum(detail.line_total)                  (reconciles to silver)
--   product_cost     = sum(order_quantity * product.standard_cost)
--   gross_margin     = product_revenue - product_cost
--   gross_margin_pct = gross_margin / product_revenue * 100
--
-- Cost caveat: standard_cost is the CURRENT catalog cost, not the cost as of the
-- sale date. A point-in-time margin would join slv_production_product_cost_history
-- on the order-date range; here we use the catalog cost and say so.

SELECT
    toYear(assumeNotNull(h.order_date))                  AS sales_year,
    assumeNotNull(d.product_id)                          AS product_id,
    coalesce(p.product_name, 'Unknown')                  AS product_name,
    coalesce(p.category_name, 'Uncategorized')           AS category_name,
    coalesce(p.subcategory_name, 'Uncategorized')        AS subcategory_name,

    count()                                              AS order_line_count,
    sum(ifNull(d.order_quantity, 0))                     AS units_sold,
    round(sum(ifNull(d.line_total, 0)), 2)               AS product_revenue,
    round(sum(ifNull(d.order_quantity, 0) * ifNull(p.standard_cost, 0)), 2)
                                                         AS product_cost,
    round(sum(ifNull(d.line_total, 0))
          - sum(ifNull(d.order_quantity, 0) * ifNull(p.standard_cost, 0)), 2)
                                                         AS gross_margin,
    round((sum(ifNull(d.line_total, 0))
           - sum(ifNull(d.order_quantity, 0) * ifNull(p.standard_cost, 0)))
          / nullIf(sum(ifNull(d.line_total, 0)), 0) * 100, 2)
                                                         AS gross_margin_pct,
    round(sum(ifNull(d.line_total, 0)) / nullIf(sum(ifNull(d.order_quantity, 0)), 0), 2)
                                                         AS avg_unit_price,
    round(any(ifNull(p.standard_cost, 0)), 2)            AS standard_cost,
    round(any(ifNull(p.list_price, 0)), 2)               AS catalog_list_price
FROM {{ ref('slv_sales_sales_order_detail') }} AS d
JOIN {{ ref('slv_sales_sales_order_header') }} AS h
    ON d.sales_order_id = h.sales_order_id
LEFT JOIN {{ ref('slv_production_product') }} AS p
    ON d.product_id = p.product_id
WHERE h.order_date IS NOT NULL
GROUP BY
    sales_year,
    product_id,
    product_name,
    category_name,
    subcategory_name
