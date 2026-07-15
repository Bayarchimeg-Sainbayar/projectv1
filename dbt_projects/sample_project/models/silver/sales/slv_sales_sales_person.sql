{{ config(materialized='table') }} 
SELECT
    SP.businessentityid                            AS sales_person_id,
    SP.territoryid                                 AS territory_id,
    SP.salesquota                                  AS sales_quota,
    SP.bonus,
    SP.commissionpct                               AS commission_percent,
    SP.salesytd                                    AS sales_year_to_date,
    SP.saleslastyear                               AS sales_last_year,
    SP.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_salesperson') }} AS SP