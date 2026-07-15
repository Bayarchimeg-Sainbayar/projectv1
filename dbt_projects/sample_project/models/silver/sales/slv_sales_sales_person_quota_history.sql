{{ config(materialized='table') }} 
SELECT
    SPQH.businessentityid                            AS sales_person_id,
    SPQH.quotadate                                   AS quota_date,
    SPQH.salesquota                                  AS sales_quota,
    SPQH.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_salespersonquotahistory') }} AS SPQH

