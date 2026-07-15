{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='toYYYYMM(month_start)',
        order_by='(month_start, vendor_id)'
    )
}}

-- Gold: monthly procurement spend by vendor (purchasing / buy-side view).
-- Grain: one row per (month_start, vendor_id).
--
-- The buy-side mirror of gld_sales_monthly_territory_channel. Same recipe,
-- different domain: spend instead of revenue, vendors instead of territories.
--   product_spend = sum(header.subtotal), before tax and freight
--   total_spend   = sum(header.total_due), including tax and freight
-- Reconciles to silver purchase_order_header total_due.

SELECT
    toStartOfMonth(toDate(assumeNotNull(h.order_date)))  AS month_start,
    toYear(assumeNotNull(h.order_date))                  AS purchase_year,
    toMonth(assumeNotNull(h.order_date))                 AS purchase_month,

    assumeNotNull(h.vendor_id)                           AS vendor_id,
    coalesce(v.vendor_name, 'Unknown')                   AS vendor_name,
    coalesce(v.credit_rating, 'Unrated')                 AS credit_rating,
    if(ifNull(v.is_preferred_vendor, false), 1, 0)       AS is_preferred_vendor,

    count()                                              AS purchase_order_count,
    countIf(h.status = 'Complete')                       AS completed_po_count,
    countIf(h.status = 'Rejected')                       AS rejected_po_count,

    round(sum(ifNull(h.subtotal, 0)), 2)                 AS product_spend,
    round(sum(ifNull(h.tax_amount, 0)), 2)               AS tax_amount,
    round(sum(ifNull(h.freight, 0)), 2)                  AS freight_amount,
    round(sum(ifNull(h.total_due, 0)), 2)                AS total_spend,
    round(avg(ifNull(h.total_due, 0)), 2)                AS avg_po_value
FROM {{ ref('slv_purchasing_purchase_order_header') }} AS h
LEFT JOIN {{ ref('slv_purchasing_vendor') }} AS v
    ON h.vendor_id = v.vendor_id
WHERE h.order_date IS NOT NULL
GROUP BY
    month_start,
    purchase_year,
    purchase_month,
    vendor_id,
    vendor_name,
    credit_rating,
    is_preferred_vendor
