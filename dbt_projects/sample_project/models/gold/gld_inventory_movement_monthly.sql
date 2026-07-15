{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='toYYYYMM(month_start)',
        order_by='(month_start, product_id)'
    )
}}

-- Gold: monthly inventory movement by product (stock-flow view).
-- Grain: one row per (month_start, product_id), keyed on transaction_date.
--
-- A FLOW table built from transaction_history. The new idea is SIGNED movement:
-- the raw quantity is always positive, so direction comes from the type.
--   units_in     = Work Order + Purchase Order receipts
--   units_out    = Sales Order issues
--   net_movement = units_in - units_out
-- Reconciles to silver: units_in + units_out == sum(quantity).
--
-- Data note: transaction_history covers only ~2024-07 to 2025-08 in this layer,
-- so this is a recent-window flow table, not full history.

SELECT
    toStartOfMonth(toDate(assumeNotNull(t.transaction_date)))  AS month_start,
    toYear(assumeNotNull(t.transaction_date))                  AS movement_year,
    toMonth(assumeNotNull(t.transaction_date))                 AS movement_month,
    assumeNotNull(t.product_id)                          AS product_id,
    coalesce(p.product_name, 'Unknown')                  AS product_name,
    coalesce(p.category_name, 'Uncategorized')           AS category_name,

    count()                                              AS transaction_count,
    sumIf(ifNull(t.quantity, 0), t.transaction_type IN ('Work Order', 'Purchase Order'))
                                                         AS units_in,
    sumIf(ifNull(t.quantity, 0), t.transaction_type = 'Sales Order')
                                                         AS units_out,
    sumIf(ifNull(t.quantity, 0), t.transaction_type IN ('Work Order', 'Purchase Order'))
      - sumIf(ifNull(t.quantity, 0), t.transaction_type = 'Sales Order')
                                                         AS net_movement,
    sumIf(ifNull(t.quantity, 0), t.transaction_type = 'Work Order')     AS work_order_units,
    sumIf(ifNull(t.quantity, 0), t.transaction_type = 'Purchase Order') AS purchase_units,
    sumIf(ifNull(t.quantity, 0), t.transaction_type = 'Sales Order')    AS sales_units,
    round(sum(ifNull(t.actual_cost, 0)), 2)              AS movement_cost
FROM {{ ref('slv_production_transaction_history') }} AS t
LEFT JOIN {{ ref('slv_production_product') }} AS p
    ON t.product_id = p.product_id
WHERE t.transaction_date IS NOT NULL
GROUP BY
    month_start,
    movement_year,
    movement_month,
    product_id,
    product_name,
    category_name