-- Reconciliation: gold total_spend must equal silver PO header total_due.
-- Returns a row only when the gap exceeds tolerance -> dbt test fails.
SELECT silver_total, gold_total, abs(silver_total - gold_total) AS diff
FROM (
    SELECT
        (SELECT sum(ifNull(total_due, 0))
         FROM {{ ref('slv_purchasing_purchase_order_header') }}
         WHERE order_date IS NOT NULL)                  AS silver_total,
        (SELECT sum(total_spend)
         FROM {{ ref('gld_procurement_monthly_vendor') }}) AS gold_total
)
WHERE abs(silver_total - gold_total) > 1.0
