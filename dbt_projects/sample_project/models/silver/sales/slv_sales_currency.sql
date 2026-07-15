{{ config(materialized='table') }} 
SELECT
    CURR.currencycode                                AS currency_code,
    CURR.name                                        AS currency_name,
    CURR.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_currency') }} AS CURR
WHERE CURR.name IS NOT NULL

