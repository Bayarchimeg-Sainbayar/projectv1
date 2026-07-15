{{
    config(
        materialized='table',
        engine='MergeTree()',
        order_by='(department_name, employee_id)'
    )
}}

-- Gold: current employee compensation master (HR dimension).
-- Grain: one row per current employee.
--
-- A CURRENT-STATE dimension, built by collapsing two HISTORY tables to "as of
-- now". This is the key new pattern of the session:
--   pay_rate   = argMax(pay_rate, rate_change_date)   -- the latest rate per employee
--   department = the employee's is_current department row
-- argMax picks the value tied to the most recent rate_change_date, which is how
-- you read "the current row" out of a slowly-changing history table without a
-- window function.
--
-- annualized_pay_estimate uses a 2080-hour work year; for salaried staff the
-- stored rate is already periodic, so treat it as an estimate, not payroll.
-- Reconciles to the count of current employees.

WITH latest_pay AS (
    SELECT
        employee_id,
        argMax(pay_rate, rate_change_date)      AS pay_rate,
        argMax(pay_frequency, rate_change_date) AS pay_frequency,
        max(rate_change_date)                   AS last_rate_change_date
    FROM {{ ref('slv_humanresources_employee_pay_history') }}
    GROUP BY employee_id
),

current_dept AS (
    SELECT
        employee_id,
        department_name,
        dep_group_name,
        shift_name
    FROM {{ ref('slv_humanresources_employee_departmenthistory') }}
    WHERE is_current = 1
)

SELECT
    e.employee_id                                        AS employee_id,
    coalesce(e.job_title, 'Unknown')                     AS job_title,
    coalesce(cd.department_name, 'Unassigned')           AS department_name,
    coalesce(cd.dep_group_name, 'Unassigned')     AS department_group_name,
    coalesce(cd.shift_name, 'Unknown')                   AS shift_name,
    coalesce(e.gender, 'Unknown')                        AS gender,
    coalesce(e.marital_status, 'Unknown')                AS marital_status,
    if(ifNull(e.is_salaried, false), 1, 0)               AS is_salaried,
    e.hire_date                                          AS hire_date,
    dateDiff('year', toDate(e.hire_date), today())       AS tenure_years,

    round(ifNull(lp.pay_rate, 0), 2)                     AS pay_rate,
    coalesce(lp.pay_frequency, 'Unknown')                AS pay_frequency,
    lp.last_rate_change_date                             AS last_rate_change_date,
    round(ifNull(lp.pay_rate, 0) * 2080, 2)              AS annualized_pay_estimate,
    ifNull(e.vacation_hours, 0)                          AS vacation_hours,
    ifNull(e.sick_leave_hours, 0)                        AS sick_leave_hours
FROM {{ ref('slv_humanresources_employee') }} AS e
LEFT JOIN latest_pay AS lp
    ON e.employee_id = lp.employee_id
LEFT JOIN current_dept AS cd
    ON e.employee_id = cd.employee_id   
