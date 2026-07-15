SELECT
    CRC.countryregioncode                           AS country_region_code,
    CRC.currencycode                                AS currency_code,
    CRC.modifieddate                                AS modified_date
FROM bronze.sales_countryregioncurrency AS CRC
