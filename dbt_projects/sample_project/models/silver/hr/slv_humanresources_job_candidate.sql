{{ config(materialized='table') }} 

SELECT
    JC.jobcandidateid                              AS job_candidate_id,
    JC.businessentityid                            AS hired_employee_id,
    JC.businessentityid IS NOT NULL                AS is_hired,
    JC.modifieddate                                AS modified_date
FROM {{ source('bronze', 'humanresources_jobcandidate') }} AS JC
