{{ config(materialized='table') }} 
SELECT
    CULT.cultureid                                   AS culture_id,
    CULT.name                                        AS culture_name,
    CULT.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_culture') }}  AS CULT
WHERE CULT.name IS NOT NULL
