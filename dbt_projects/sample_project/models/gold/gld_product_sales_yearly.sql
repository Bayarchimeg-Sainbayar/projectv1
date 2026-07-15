{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='sales_year',
        order_by='(sales_year, category_name, product_id)'
    )
}}

-- Gold: yearly product performance.
-- Grain: one row per (sales_year, product_id).
--
-- Business definitions:
--   product_revenue     = sum(detail.line_total)   (product-grain money)
--   realized_unit_price = product_revenue / units_sold
--   promo_discount_amount = sum(quantity * unit_price * discount_rate)
--
-- Note: product-grain tables must use detail-level money. Header subtotal is
-- order-grain and cannot be assigned to one product without allocation logic.

SELECT
    toYear(assumeNotNull(h.order_date))                  AS sales_year,
    p.product_id                                         AS product_id,
    coalesce(p.product_name, 'Unknown')                  AS product_name,
    coalesce(p.product_number, 'Unknown')                AS product_number,
    coalesce(p.category_name, 'Uncategorized')           AS category_name,
    coalesce(p.subcategory_name, 'Uncategorized')        AS subcategory_name,
    coalesce(p.model_name, 'Unknown')                    AS model_name,
    coalesce(p.color, 'Unknown')                         AS color,
    ifNull(p.is_active, 0)                               AS is_active,
    if(ifNull(p.is_salable, false), 1, 0)                AS is_salable,

    count()                                              AS order_line_count,
    uniqExact(d.sales_order_id)                          AS orders_with_product,
    sum(ifNull(d.order_quantity, 0))                     AS units_sold,
    round(sum(ifNull(d.line_total, 0)), 2)               AS product_revenue,
    round(sum(ifNull(d.order_quantity, 0) * ifNull(d.unit_price, 0) * ifNull(d.unit_price_discount, 0)), 2)
                                                         AS promo_discount_amount,
    round(sum(ifNull(d.line_total, 0)) / nullIf(sum(ifNull(d.order_quantity, 0)), 0), 2)
                                                         AS realized_unit_price,
    round(any(ifNull(p.list_price, 0)), 2)               AS catalog_list_price,
    round(any(ifNull(p.standard_cost, 0)), 2)            AS standard_cost,
    min(toDate(assumeNotNull(h.order_date)))             AS first_order_date,
    max(toDate(assumeNotNull(h.order_date)))             AS last_order_date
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
    product_number,
    category_name,
    subcategory_name,
    model_name,
    color,
    is_active,
    is_salable
