{{ config(materialized='table') }} 
SELECT
    PV.productid                                   AS product_id,
    PV.businessentityid                            AS vendor_id,
    PV.averageleadtime                             AS average_lead_time,
    PV.standardprice                               AS standard_price,
    PV.lastreceiptcost                             AS last_receipt_cost,
    PV.lastreceiptdate                             AS last_receipt_date,
    PV.minorderqty                                 AS min_order_quantity,
    PV.maxorderqty                                 AS max_order_quantity,
    PV.onorderqty                                  AS on_order_quantity,
    PV.unitmeasurecode                             AS unit_measure_code,
    PV.modifieddate                                AS modified_date
FROM {{ source('bronze', 'purchasing_productvendor') }}  AS PV