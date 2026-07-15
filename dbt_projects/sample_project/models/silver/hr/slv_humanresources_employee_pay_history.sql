{{ config(materialized='table') }} 

SELECT
    EPH.businessentityid                            AS employee_id,
    EPH.ratechangedate                              AS rate_change_date,
    EPH.rate                                        AS pay_rate,
    CASE EPH.payfrequency
        WHEN 1 THEN 'Monthly'
        WHEN 2 THEN 'Bi-Weekly'
        ELSE CAST(EPH.payfrequency AS String)
    END                                         AS pay_frequency,
    EPH.modifieddate                                AS modified_date
FROM {{ source('bronze', 'humanresources_employeepayhistory') }} AS EPH
WHERE EPH.rate IS NOT NULL


