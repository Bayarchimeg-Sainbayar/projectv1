SELECT
    CURR.currencycode                                AS currency_code,
    CURR.name                                        AS currency_name,
    CURR.modifieddate                                AS modified_date
FROM bronze.sales_currency AS CURR
WHERE CURR.name IS NOT NULL
