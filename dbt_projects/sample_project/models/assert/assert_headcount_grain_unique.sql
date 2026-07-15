-- Grain test: one row per department_id.
SELECT department_id, count() AS n
FROM {{ ref('gld_headcount_by_department') }}
GROUP BY department_id
HAVING n > 1
