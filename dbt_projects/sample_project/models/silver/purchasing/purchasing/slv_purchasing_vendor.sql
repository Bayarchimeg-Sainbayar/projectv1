{{ config(materialized='table') }} 
SELECT
    VEND.businessentityid                            AS vendor_id,
    VEND.accountnumber                               AS account_number,
    VEND.name                                        AS vendor_name,
    CASE VEND.creditrating
        WHEN 1 THEN 'Superior'
        WHEN 2 THEN 'Excellent'
        WHEN 3 THEN 'Above Average'
        WHEN 4 THEN 'Average'
        WHEN 5 THEN 'Below Average'
        ELSE CAST(VEND.creditrating AS String)
    END                                         AS credit_rating,
    VEND.preferredvendorstatus                       AS is_preferred_vendor,
    VEND.purchasingwebserviceurl                     AS purchasing_web_service_url,
    VEND.modifieddate                                AS modified_date
FROM {{ source('bronze', 'purchasing_vendor') }}  AS VEND
WHERE VEND.activeflag = true

