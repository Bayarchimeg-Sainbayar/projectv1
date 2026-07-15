-- Grain test: one row per (month_start, product_id).
SELECT month_start, product_id, count() AS n
FROM {{ ref('gld_work_order_production_monthly') }}
GROUP BY month_start, product_id
HAVING n > 1
