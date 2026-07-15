{{ config(materialized='table') }} 
SELECT
    SM.shipmethodid                                AS ship_method_id,
    SM.name                                        AS ship_method_name,
    SM.shipbase                                    AS ship_base,
    SM.shiprate                                    AS ship_rate,
    SM.modifieddate                                AS modified_date
FROM {{ source('bronze', 'purchasing_shipmethod') }}  AS SM
WHERE SM.name IS NOT NULL
