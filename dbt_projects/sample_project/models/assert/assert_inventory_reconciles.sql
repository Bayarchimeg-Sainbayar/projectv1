-- Reconciliation: gold quantity_on_hand must equal silver inventory quantity.
SELECT silver_total, gold_total
FROM (
    SELECT
        (SELECT sum(ifNull(quantity, 0))
         FROM {{ ref('slv_production_productinventory') }})  AS silver_total,
        (SELECT sum(quantity_on_hand)
         FROM {{ ref('gld_inventory_by_location') }})         AS gold_total
)
WHERE silver_total != gold_total
