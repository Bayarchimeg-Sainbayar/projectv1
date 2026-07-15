-- Reconciliation: gold units_scrapped must equal silver work_order scrapped.
-- This is the test that would catch a routing fan-out (it would ~triple here).
SELECT silver_total, gold_total
FROM (
    SELECT
        (SELECT sum(ifNull(scrapped_quantity, 0))
         FROM {{ ref('slv_production_work_order') }}
         WHERE start_date IS NOT NULL)                  AS silver_total,
        (SELECT sum(units_scrapped)
         FROM {{ ref('gld_work_order_production_monthly') }}) AS gold_total
)
WHERE silver_total != gold_total
