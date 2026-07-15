{{ config(materialized='table') }} 

SELECT
    PLPH.productid                                   AS product_id,
    PLPH.startdate                                   AS start_date,
    PLPH.enddate                                     AS end_date,
    PLPH.enddate IS NULL                             AS is_current,
    PLPH.listprice                                   AS list_price,
    PLPH.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_productlistpricehistory') }}  AS PLPH
WHERE PLPH.listprice IS NOT NULL
