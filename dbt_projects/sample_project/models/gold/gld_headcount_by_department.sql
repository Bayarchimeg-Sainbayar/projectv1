{{
    config(
        materialized='table',
        engine='MergeTree()',
        order_by='(department_name,department_group_name)'
    )
}}

-- Gold: current workforce headcount by department (HR snapshot).
-- Grain: one row per department (current assignments only).
--
-- A PERIODIC SNAPSHOT of who works where today. Built from the CURRENT rows of
-- employee_department_history (is_current = 1) joined to the current employee
-- master. Each current employee has exactly one current department row, so the
-- join does not fan out.
--   headcount = count of current employees in the department
-- Reconciles to the count of current employees that have a current department.

WITH current_dept AS (
    SELECT
        employee_id,
        department_id,
        department_name,
        dep_group_name,
        shift_name
    FROM {{ ref('slv_humanresources_employee_departmenthistory') }}
)

SELECT
    cd.department_id                                     AS department_id,
    coalesce(cd.department_name, 'Unknown')              AS department_name,
    coalesce(cd.dep_group_name, 'Unknown')              AS department_group_name,

    count()                                              AS headcount,
    countIf(ifNull(e.is_salaried, false))                AS salaried_headcount,
    countIf(NOT ifNull(e.is_salaried, false))            AS hourly_headcount,
    countIf(e.gender = 'Female')                         AS female_headcount,
    countIf(e.gender = 'Male')                           AS male_headcount,
    round(avg(ifNull(e.vacation_hours, 0)), 1)           AS avg_vacation_hours,
    round(avg(ifNull(e.sick_leave_hours, 0)), 1)         AS avg_sick_leave_hours,
    round(avg(dateDiff('year', toDate(e.hire_date), today())), 1)
                                                         AS avg_tenure_years,
    uniqExact(cd.shift_name)                             AS distinct_shifts
FROM current_dept AS cd
JOIN {{ ref('slv_humanresources_employee') }} AS e
    ON cd.employee_id = e.employee_id
GROUP BY
    department_id,
    department_name,
    department_group_name
