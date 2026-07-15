{{ config(materialized='table') }} 
SELECT
    FXRATE.currencyrateid                              AS currency_rate_id,
    FXRATE.currencyratedate                            AS currency_rate_date,
    FXRATE.fromcurrencycode                            AS from_currency_code,
    FXRATE.tocurrencycode                              AS to_currency_code,
    FXRATE.averagerate                                 AS average_rate,
    FXRATE.endofdayrate                                AS end_of_day_rate,
    FXRATE.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_currencyrate') }} AS FXRATE
