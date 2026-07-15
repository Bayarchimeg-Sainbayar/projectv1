{{ config(materialized='table') }} 
SELECT
    STORE.businessentityid                            AS store_id,
    STORE.name                                        AS store_name,
    STORE.salespersonid                               AS sales_person_id,
    STORE.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_store') }} AS STORE
WHERE STORE.name IS NOT NULL
