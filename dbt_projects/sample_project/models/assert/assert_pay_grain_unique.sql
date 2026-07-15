-- Grain test: one row per employee_id.
SELECT employee_id, count() AS n
FROM {{ ref('gld_employee_pay_current') }}
GROUP BY employee_id
HAVING n > 1
