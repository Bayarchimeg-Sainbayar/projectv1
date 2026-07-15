{{ config(materialized='table') }} 
SELECT
    ST.territoryid                                 AS territory_id,
    ST.name                                        AS territory_name,
    ST.countryregioncode                           AS country_region_code,
    ST.`group`                                     AS territory_group,
    ST.salesytd                                    AS sales_year_to_date,
    ST.saleslastyear                               AS sales_last_year,
    ST.costytd                                     AS cost_year_to_date,
    ST.costlastyear                                AS cost_last_year,
    ST.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_salesterritory') }} AS ST
