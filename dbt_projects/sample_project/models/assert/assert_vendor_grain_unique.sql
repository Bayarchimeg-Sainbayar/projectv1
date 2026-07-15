-- Grain test: one row per (purchase_year, vendor_id).
SELECT purchase_year, vendor_id, count() AS n
FROM {{ ref('gld_vendor_performance_yearly') }}
GROUP BY purchase_year, vendor_id
HAVING n > 1
