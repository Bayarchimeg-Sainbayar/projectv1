{{ config(materialized='table') }} 
SELECT
    PCC.businessentityid                            AS person_id,
    PCC.creditcardid                                AS credit_card_id,
    PCC.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_personcreditcard') }} AS PCC
