-- Reconciliation: gold received_quantity must equal silver PO detail received.
-- Integer quantity, so this is exact (no float tolerance needed).
SELECT silver_total, gold_total
FROM (
    SELECT
        (SELECT sum(ifNull(d.received_quantity, 0))
         FROM {{ ref('slv_purchasing_purchase_order_detail') }} AS d
         JOIN {{ ref('slv_purchasing_purchase_order_header') }} AS h
           ON d.purchase_order_id = h.purchase_order_id
         WHERE h.order_date IS NOT NULL)                AS silver_total,
        (SELECT sum(received_quantity)
         FROM {{ ref('gld_vendor_performance_yearly') }}) AS gold_total
)
WHERE silver_total != gold_total
