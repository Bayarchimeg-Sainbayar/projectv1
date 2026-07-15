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
    CASE PROD.productline
        WHEN 'R' THEN 'Road'
        WHEN 'M' THEN 'Mountain'
        WHEN 'T' THEN 'Touring'
        WHEN 'S' THEN 'Standard'
        ELSE PROD.productline
    END                                         AS product_line,
    CASE PROD.class
        WHEN 'H' THEN 'High'
        WHEN 'M' THEN 'Medium'
        WHEN 'L' THEN 'Low'
        ELSE PROD.class
    END                                         AS class,
    CASE PROD.style
        WHEN 'W' THEN 'Womens'
        WHEN 'M' THEN 'Mens'
        WHEN 'U' THEN 'Universal'
        ELSE PROD.style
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
    PM.name                                        AS model_name
    UM.unitmeasurecode                             AS unit_measure_code,
    UM.name                                        AS unit_measure_name,
    sum.name                                       AS weight_unit_measure_name
FROM bronze.production_workorder AS WO

FROM bronze.production_product AS PROD
left join bronze.production_productsubcategory AS PSC on psc.productsubcategoryid = prod.productsubcategoryid
left join bronze.production_productcategory AS PC on pc.productcategoryid = psc.productcategoryid
left join bronze.production_productmodel AS PM on pm.productmodelid = prod.productmodelid
left join bronze.production_unitmeasure AS UM on um.unitmeasurecode = prod.sizeunitmeasurecode
left join bronze.production_unitmeasure AS SUM on sum.unitmeasurecode = prod.weightunitmeasurecode
