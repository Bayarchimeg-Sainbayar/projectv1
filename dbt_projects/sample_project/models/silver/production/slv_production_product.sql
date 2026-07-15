{{ config(materialized='table') }} 

SELECT
    PROD.productid                                   AS product_id,
    PROD.name                                        AS product_name,
    PROD.productnumber                               AS product_number,
    PROD.makeflag                                    AS is_manufactured,
    PROD.finishedgoodsflag                           AS is_salable,
    PROD.color,
    PROD.safetystocklevel                            AS safety_stock_level,
    PROD.reorderpoint                                AS reorder_point,
    PROD.standardcost                                AS standard_cost,
    PROD.listprice                                   AS list_price,
    PROD.size,
    PROD.sizeunitmeasurecode                         AS size_unit_measure_code,
    PROD.weightunitmeasurecode                       AS weight_unit_measure_code,
    PROD.weight,
    PROD.daystomanufacture                           AS days_to_manufacture,
    CASE 
        WHEN PROD.productline = 'R' THEN 'Road'
        WHEN PROD.productline = 'M' THEN 'Mountain'
        WHEN PROD.productline = 'T' THEN 'Touring'
        WHEN PROD.productline = 'S' THEN 'Standard'
        ELSE NULL
    END                                         AS product_line,
    CASE 
        WHEN trim(PROD.class) = 'H' THEN 'High'
        WHEN trim(PROD.class) = 'M' THEN 'Medium'
        WHEN trim(PROD.class) = 'L' THEN 'Low'
        ELSE PROD.class
    END                                         AS class,
    CASE 
        WHEN PROD.style = 'W' THEN 'Womens'
        WHEN PROD.style = 'M' THEN 'Mens'
        WHEN PROD.style = 'U' THEN 'Universal'
        ELSE NULL
    END                                         AS style,
    PROD.productsubcategoryid                        AS product_subcategory_id,
    PROD.productmodelid                              AS product_model_id,
    PROD.sellstartdate                               AS sell_start_date,
    PROD.sellenddate                                 AS sell_end_date,
    PROD.discontinueddate                            AS discontinued_date,
    PROD.discontinueddate IS NULL                    AS is_active,

    PSC.name                                       AS subcategory_name,
    PC.productcategoryid                           AS product_category_id,
    PC.name                                        AS category_name,
    PM.name                                        AS model_name,
    UM.unitmeasurecode                             AS unit_measure_code,
    UM.name                                        AS unit_measure_name,
    SUM.name                                       AS weight_unit_measure_name

FROM {{ source('bronze', 'production_product') }} AS PROD
left join {{ source('bronze', 'production_productsubcategory') }} AS PSC on PSC.productsubcategoryid = PROD.productsubcategoryid
left join {{ source('bronze', 'production_productcategory') }} AS PC on PC.productcategoryid = PSC.productcategoryid
left join {{ source('bronze', 'production_productmodel') }} AS PM on PM.productmodelid = PROD.productmodelid
left join {{ source('bronze', 'production_unitmeasure') }} AS UM on UM.unitmeasurecode = PROD.sizeunitmeasurecode
left join {{ source('bronze', 'production_unitmeasure') }} AS SUM on SUM.unitmeasurecode = PROD.weightunitmeasurecode
