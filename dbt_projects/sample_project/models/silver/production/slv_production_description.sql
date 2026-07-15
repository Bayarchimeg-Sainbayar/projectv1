{{ config(materialized='table') }} 

SELECT
    PD.productdescriptionid                        AS product_description_id,
    PD.description,
    PD.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_productdescription') }}  AS PD
WHERE PD.description IS NOT NULL
