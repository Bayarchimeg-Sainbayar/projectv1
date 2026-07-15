{{ config(materialized='table') }} 
SELECT
    SOD.salesorderid                                AS sales_order_id,
    SOD.salesorderdetailid                          AS sales_order_detail_id,
    SOD.carriertrackingnumber                       AS carrier_tracking_number,
    SOD.orderqty                                    AS order_quantity,
    SOD.productid                                   AS product_id,
    SOD.specialofferid                              AS special_offer_id,
    SOD.unitprice                                   AS unit_price,
    SOD.unitpricediscount                           AS unit_price_discount,
    SOD.linetotal                                   AS line_total,
    SOD.modifieddate                                AS modified_date
FROM {{ source('bronze', 'sales_salesorderdetail') }} AS SOD