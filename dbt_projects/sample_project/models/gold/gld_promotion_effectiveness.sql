{{
    config(
        materialized='table',
        engine='MergeTree()',
        order_by='(special_offer_id)'
    )
}}

-- Gold: promotion / special-offer effectiveness.
-- Grain: one row per (special_offer_id).
--
-- The new idea is DISCOUNT decomposition: list value vs realized revenue.
--   list_revenue    = sum(order_quantity * unit_price)
--   gross_revenue   = sum(line_total)                 (reconciles to silver)
--   discount_amount = sum(order_quantity * unit_price * unit_price_discount)
--
-- Every order line carries a special_offer_id (offer 1 = no discount), so
-- gross_revenue across all offers reconciles to the silver detail line_total.
--
-- The offer lookup (slv_sales_special_offer_product) is one row per
-- (offer, product); it is collapsed to that grain in a CTE so the LEFT JOIN
-- cannot fan out the order lines.

WITH offer AS (
    SELECT
        special_offer_id,
        product_id,
        any(offer_type)                 AS offer_type
    FROM {{ ref('slv_sales_special_offer') }}
    GROUP BY special_offer_id, product_id
)

SELECT
    ifNull(d.special_offer_id, 0)                        AS special_offer_id,
    coalesce(any(o.offer_type), 'No Offer')              AS offer_type,

    count()                                              AS order_line_count,
    uniqExact(d.sales_order_id)                          AS distinct_orders,
    uniqExact(d.product_id)                              AS distinct_products,
    sum(ifNull(d.order_quantity, 0))                     AS units_sold,
    round(sum(ifNull(d.order_quantity, 0) * ifNull(d.unit_price, 0)), 2)
                                                         AS list_revenue,
    round(sum(ifNull(d.line_total, 0)), 2)               AS gross_revenue,
    round(sum(ifNull(d.order_quantity, 0) * ifNull(d.unit_price, 0) * ifNull(d.unit_price_discount, 0)), 2)
                                                         AS discount_amount,
    round(avg(ifNull(d.unit_price_discount, 0)) * 100, 2) AS avg_discount_pct
FROM {{ ref('slv_sales_sales_order_detail') }} AS d
LEFT JOIN offer AS o
    ON d.special_offer_id = o.special_offer_id
   AND d.product_id = o.product_id
GROUP BY
    special_offer_id
