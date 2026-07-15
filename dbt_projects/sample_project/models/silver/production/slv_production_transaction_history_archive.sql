{{ config(materialized='table') }} 
SELECT
    THA.transactionid                               AS transaction_id,
    THA.productid                                   AS product_id,
    THA.referenceorderid                            AS reference_order_id,
    THA.referenceorderlineid                        AS reference_order_line_id,
    THA.transactiondate                             AS transaction_date,
    CASE THA.transactiontype
        WHEN 'W' THEN 'Work Order'
        WHEN 'S' THEN 'Sales Order'
        WHEN 'P' THEN 'Purchase Order'
        ELSE THA.transactiontype
    END                                         AS transaction_type,
    THA.quantity,
    THA.actualcost                                  AS actual_cost,
    THA.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_transactionhistoryarchive') }}  AS THA


