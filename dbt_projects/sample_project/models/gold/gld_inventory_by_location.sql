{{
    config(
        materialized='table',
        engine='MergeTree()',
        order_by='(location_id, product_id)'
    )
}}

-- Gold: current inventory on hand by product and location (snapshot view).
-- Grain: one row per (product_id, location_id).
--
-- A PERIODIC SNAPSHOT, not a period fact: it has NO date dimension. It answers
-- "what do we hold right now," not "what happened in month X." Note the config
-- has no partition_by for that reason.
--   quantity_on_hand = sum(quantity)                 (across shelf/bin in a location)
--   inventory_value  = sum(quantity * standard_cost)
--   below_reorder    = quantity_on_hand < product reorder_point
-- Reconciles to silver product_inventory sum(quantity).
--
-- Caveat to teach: reorder_point and safety_stock_level are PRODUCT-wide, not
-- per location, so below_reorder_point is a location-level approximation.

SELECT
    pi.product_id                                        AS product_id,
    coalesce(p.product_name, 'Unknown')                  AS product_name,
    coalesce(p.category_name, 'Unknown')                 AS category_name,
    coalesce(p.subcategory_name, 'Uncategorized')        AS subcategory_name,

    pi.location_id                                       AS location_id,
    coalesce(pi.location_name, 'Unknown')                AS location_name,

    sum(ifNull(pi.quantity, 0))                          AS quantity_on_hand,
    round(sum(ifNull(pi.quantity, 0) * ifNull(p.standard_cost, 0)), 2)
                                                         AS inventory_value,
    round(any(ifNull(p.standard_cost, 0)), 2)            AS standard_cost,
    any(ifNull(p.reorder_point, 0))                      AS reorder_point,
    any(ifNull(p.safety_stock_level, 0))                 AS safety_stock_level,
    if(sum(ifNull(pi.quantity, 0)) < sum(ifNull(p.reorder_point, 0)), 1, 0)
                                                         AS below_reorder_point
FROM {{ ref('slv_production_productinventory') }} AS pi
LEFT JOIN {{ ref('slv_production_product') }} AS p
    ON pi.product_id = p.product_id
GROUP BY
    product_id,
    product_name,
    category_name,
    subcategory_name,
    location_id,
    location_name
