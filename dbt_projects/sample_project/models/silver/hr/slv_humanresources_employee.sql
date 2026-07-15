{{ config(materialized='table') }} 
SELECT
    EMP.businessentityid                            AS employee_id,
    EMP.nationalidnumber                            AS national_id_number,
    EMP.loginid                                     AS login_id,
    EMP.organizationnode                            AS organization_node,
    EMP.organizationlevel                           AS organization_level,
    EMP.jobtitle                                    AS job_title,
    EMP.birthdate                                   AS birth_date,
    CASE EMP.maritalstatus
        WHEN 'M' THEN 'Married'
        WHEN 'S' THEN 'Single'
        ELSE EMP.maritalstatus
    END                                         AS marital_status,
    CASE EMP.gender
        WHEN 'M' THEN 'Male'
        WHEN 'F' THEN 'Female'
        ELSE EMP.gender
    END                                         AS gender,
    EMP.hiredate                                    AS hire_date,
    EMP.salariedflag                                AS is_salaried,
    EMP.vacationhours                               AS vacation_hours,
    EMP.sickleavehours                              AS sick_leave_hours,
    EMP.currentflag                                 AS is_current,
    EMP.modifieddate                                AS modified_date
FROM {{ source('bronze', 'humanresources_employee') }} AS EMP
WHERE EMP.currentflag = true