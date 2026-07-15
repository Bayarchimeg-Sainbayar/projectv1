{{ config(materialized='table') }} 
SELECT
    TH.transactionid                               AS transaction_id,
    TH.productid                                   AS product_id,
    TH.referenceorderid                            AS reference_order_id,
    TH.referenceorderlineid                        AS reference_order_line_id,
    TH.transactiondate                             AS transaction_date,
    CASE TH.transactiontype
        WHEN 'W' THEN 'Work Order'
        WHEN 'S' THEN 'Sales Order'
        WHEN 'P' THEN 'Purchase Order'
        ELSE TH.transactiontype
    END                                         AS transaction_type,
    TH.quantity,
    TH.actualcost                                  AS actual_cost,
    TH.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_transactionhistory') }}  AS TH
