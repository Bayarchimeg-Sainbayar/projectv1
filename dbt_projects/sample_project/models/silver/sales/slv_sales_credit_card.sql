{{ config(materialized='table') }} 
SELECT
    CC.creditcardid                                AS credit_card_id,
    CC.cardtype                                    AS card_type,
    concat('************', right(CC.cardnumber, 4)) AS card_number_masked,
    CC.expmonth                                    AS expiry_month,
    CC.expyear                                     AS expiry_year,
    CC.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_creditcard') }} AS CC
WHERE CC.cardnumber IS NOT NULL

