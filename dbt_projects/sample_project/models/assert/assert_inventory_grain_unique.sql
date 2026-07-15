-- Grain test: one row per (product_id, location_id).
SELECT product_id, location_id, count() AS n
FROM {{ ref('gld_inventory_by_location') }}
GROUP BY product_id, location_id
HAVING n > 1
