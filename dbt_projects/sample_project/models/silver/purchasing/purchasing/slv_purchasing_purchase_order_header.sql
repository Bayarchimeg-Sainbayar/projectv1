{{ config(materialized='table') }} 
SELECT
    POH.purchaseorderid                             AS purchase_order_id,
    POH.revisionnumber                              AS revision_number,
    CASE POH.status
        WHEN 1 THEN 'Pending'
        WHEN 2 THEN 'Approved'
        WHEN 3 THEN 'Rejected'
        WHEN 4 THEN 'Complete'
        ELSE CAST(POH.status AS String)
    END                                         AS status,
    POH.employeeid                                  AS created_by_employee_id,
    POH.vendorid                                    AS vendor_id,
    POH.shipmethodid                                AS ship_method_id,
    POH.orderdate                                   AS order_date,
    POH.shipdate                                    AS ship_date,
    POH.subtotal,
    POH.taxamt                                      AS tax_amount,
    POH.freight,
    POH.totaldue                                    AS total_due,
    POH.modifieddate                                AS modified_date
FROM {{ source('bronze', 'purchasing_purchaseorderheader') }}  AS POH
