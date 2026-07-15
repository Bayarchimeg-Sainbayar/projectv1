SELECT
    CR.countryregioncode                           AS country_region_code,
    CR.name                                        AS country_region_name,
    CR.modifieddate                                AS modified_date
FROM bronze.person_countryregion AS CR
WHERE CR.name IS NOT NULL
