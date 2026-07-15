SELECT
    SOH.salesorderid                                AS sales_order_id,
    SOH.revisionnumber                              AS revision_number,
    SOH.orderdate                                   AS order_date,
    SOH.duedate                                     AS due_date,
    SOH.shipdate                                    AS ship_date,
    CASE SOH.status
        WHEN 1 THEN 'In Process'
        WHEN 2 THEN 'Approved'
        WHEN 3 THEN 'Backordered'
        WHEN 4 THEN 'Rejected'
        WHEN 5 THEN 'Shipped'
        WHEN 6 THEN 'Cancelled'
        ELSE CAST(SOH.status AS String)
    END                                         AS status,
    SOH.onlineorderflag                             AS is_online_order,
    SOH.salesordernumber                            AS sales_order_number,
    SOH.purchaseordernumber                         AS purchase_order_number,
    SOH.accountnumber                               AS account_number,
    SOH.customerid                                  AS customer_id,
    SOH.salespersonid                               AS sales_person_id,
    SOH.territoryid                                 AS territory_id,
    SOH.billtoaddressid                             AS bill_to_address_id,
    SOH.shiptoaddressid                             AS ship_to_address_id,
    SOH.shipmethodid                                AS ship_method_id,
    SOH.creditcardid                                AS credit_card_id,
    SOH.creditcardapprovalcode                      AS credit_card_approval_code,
    SOH.currencyrateid                              AS currency_rate_id,
    SOH.subtotal,
    SOH.taxamt                                      AS tax_amount,
    SOH.freight,
    SOH.totaldue                                    AS total_due,
    SOH.comment,
    SOH.modifieddate                                AS modified_date,

    SM.name                                        AS ship_method_name,
    SM.shipbase                                    AS ship_base,
    SM.shiprate                                    AS ship_rate,

    FXRATE.currencyratedate                            AS currency_rate_date,
    FXRATE.fromcurrencycode                            AS from_currency_code,
    FXRATE.tocurrencycode                              AS to_currency_code,
    FXRATE.averagerate                                 AS average_rate,
    FXRATE.endofdayrate                                AS end_of_day_rate,

    CURR.name                                        AS currency_name
FROM bronze.sales_salesorderheader AS SOH
left join bronze.purchasing_shipmethod AS SM on sm.purchasing_shipmethodid = soh.shipmethodid
left join bronze.sales_currencyrate AS FXRATE on FXRATE.currencyrateid = soh.currencyrateid
left join bronze.sales_currency AS CURR on curr.currencycode = FXRATE.tocurrencycode



