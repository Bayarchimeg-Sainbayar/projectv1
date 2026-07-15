-- Reconciliation: total headcount must equal the count of current employees
-- that have a current department row (the population the gold table covers).
SELECT silver_total, gold_total
FROM (
    SELECT
        (SELECT count()
         FROM {{ ref('slv_humanresources_employee') }} AS e
         WHERE e.employee_id IN (
            SELECT employee_id
            FROM {{ ref('slv_humanresources_employee_departmenthistory') }}
            WHERE is_current = 1
         ))                                             AS silver_total,
        (SELECT sum(headcount)
         FROM {{ ref('gld_headcount_by_department') }}) AS gold_total
)
WHERE silver_total != gold_total
