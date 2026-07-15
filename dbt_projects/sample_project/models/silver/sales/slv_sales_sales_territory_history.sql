{{ config(materialized='table') }} 
SELECT
    STH.businessentityid                            AS sales_person_id,
    STH.territoryid                                 AS territory_id,
    STH.startdate                                   AS start_date,
    STH.enddate                                     AS end_date,
    STH.enddate IS NULL                             AS is_current,
    STH.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_salesterritoryhistory') }} AS STH
