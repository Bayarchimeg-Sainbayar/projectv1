-- Grain test: one row per (month_start, vendor_id).
SELECT month_start, vendor_id, count() AS n
FROM {{ ref('gld_procurement_monthly_vendor') }}
GROUP BY month_start, vendor_id
HAVING n > 1
