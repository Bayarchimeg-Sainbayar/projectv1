-- Reconciliation: one gold row per current employee, no rows lost or fanned out.
SELECT silver_total, gold_total
FROM (
    SELECT
        (SELECT count()
         FROM {{ ref('slv_humanresources_employee') }})  AS silver_total,
        (SELECT count()
         FROM {{ ref('gld_employee_pay_current') }})      AS gold_total
)
WHERE silver_total != gold_total
