{{ config(materialized='table') }} 
SELECT
    POD.purchaseorderid                             AS purchase_order_id,
    POD.purchaseorderdetailid                       AS purchase_order_detail_id,
    POD.duedate                                     AS due_date,
    POD.orderqty                                    AS order_quantity,
    POD.productid                                   AS product_id,
    POD.unitprice                                   AS unit_price,
    POD.linetotal                                   AS line_total,
    POD.receivedqty                                 AS received_quantity,
    POD.rejectedqty                                 AS rejected_quantity,
    POD.stockedqty                                  AS stocked_quantity,
    POD.modifieddate                                AS modified_date
FROM {{ source('bronze', 'purchasing_purchaseorderdetail') }}  AS POD
