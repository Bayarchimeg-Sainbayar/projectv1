{{ config(materialized='table') }} 
SELECT
    PCH.productid                                   AS product_id,
    PCH.startdate                                   AS start_date,
    PCH.enddate                                     AS end_date,
    PCH.enddate IS NULL                             AS is_current,
    PCH.standardcost                               AS standard_cost,
    PCH.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_productcosthistory') }}  AS PCH
WHERE PCH.standardcost IS NOT NULL