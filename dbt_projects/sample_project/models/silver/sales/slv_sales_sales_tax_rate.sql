{{ config(materialized='table') }} 
SELECT
    STR.salestaxrateid                              AS sales_tax_rate_id,
    STR.stateprovinceid                             AS state_province_id,
    CASE STR.taxtype
        WHEN 1 THEN 'Retail'
        WHEN 2 THEN 'Wholesale'
        WHEN 3 THEN 'All'
        ELSE CAST(STR.taxtype AS String)
    END                                         AS tax_type,
    STR.taxrate                                     AS tax_rate,
    STR.name                                        AS tax_rate_name,
    STR.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_salestaxrate') }} AS STR