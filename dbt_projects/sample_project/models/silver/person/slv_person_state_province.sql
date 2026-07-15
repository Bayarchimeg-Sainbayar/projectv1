{{ config(materialized='table') }} 
SELECT
    SP.stateprovinceid                             AS state_province_id,
    SP.stateprovincecode                           AS state_province_code,
    SP.countryregioncode                           AS country_region_code,
    SP.isonlystateprovinceflag                     AS is_only_state_province,
    SP.name                                        AS state_province_name,
    SP.territoryid                                 AS territory_id,
    SP.modifieddate                                AS modified_date
FROM {{ source('bronze', 'person_stateprovince') }}  AS SP
WHERE SP.name IS NOT NULL

