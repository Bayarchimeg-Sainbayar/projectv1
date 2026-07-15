{{
    config(
        materialized='table',
        engine='MergeTree()',
        partition_by='purchase_year',
        order_by='(purchase_year, vendor_id)'
    )
}}

-- Gold: yearly vendor (supplier) performance and receiving quality.
-- Grain: one row per (purchase_year, vendor_id).
--
-- Operations / quality view of the buy side. Quantities and money are
-- LINE-grain, so this is built from purchase_order_detail joined to the header
-- for the vendor and the order date.
--   ordered / received / rejected drive reject_rate_pct
--   line_spend = sum(detail.line_total)   (reconciles to silver detail)
--
-- Honest-metric note: reject_rate_pct is ~3% here, so unlike the sales on-time
-- metric (which was 100% by construction) this one actually moves. The
-- receiving-quality assumption is measured, not assumed-perfect.

SELECT
    toYear(assumeNotNull(h.order_date))                  AS purchase_year,
    assumeNotNull(h.vendor_id)                           AS vendor_id,
    coalesce(v.vendor_name, 'Unknown')                   AS vendor_name,
    coalesce(v.credit_rating, 'Unrated')                 AS credit_rating,
    if(ifNull(v.is_preferred_vendor, false), 1, 0)       AS is_preferred_vendor,

    uniqExact(h.purchase_order_id)                       AS purchase_order_count,
    count()                                              AS order_line_count,
    uniqExact(d.product_id)                              AS distinct_products,

    sum(ifNull(d.order_quantity, 0))                     AS ordered_quantity,
    sum(ifNull(d.received_quantity, 0))                  AS received_quantity,
    sum(ifNull(d.rejected_quantity, 0))                  AS rejected_quantity,
    sum(ifNull(d.stocked_quantity, 0))                   AS stocked_quantity,
    round(sum(ifNull(d.rejected_quantity, 0)) / nullIf(sum(ifNull(d.received_quantity, 0)), 0) * 100, 2)
                                                         AS reject_rate_pct,

    round(sum(ifNull(d.line_total, 0)), 2)               AS line_spend,
    round(avg(dateDiff('day', toDate(h.order_date), toDate(h.ship_date))), 1)
                                                         AS avg_receipt_lag_days
FROM {{ ref('slv_purchasing_purchase_order_detail') }} AS d
JOIN {{ ref('slv_purchasing_purchase_order_header') }} AS h
    ON d.purchase_order_id = h.purchase_order_id
LEFT JOIN {{ ref('slv_purchasing_vendor') }} AS v
    ON h.vendor_id = v.vendor_id
WHERE h.order_date IS NOT NULL
GROUP BY
    purchase_year,
    vendor_id,
    vendor_name,
    credit_rating,
    is_preferred_vendor

