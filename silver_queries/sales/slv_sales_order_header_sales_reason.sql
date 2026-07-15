SELECT
    SOHSR.salesorderid                                AS sales_order_id,
    SOHSR.salesreasonid                               AS sales_reason_id,

    SRSN.name                                        AS sales_reason_name,
    SRSN.reasontype                                  AS reason_type
FROM bronze.sales_salesorderheadersalesreason AS SOHSR
left join bronze.sales_salesreason AS SRSN on srsn.salesreasonid = sohsr.salesreasonid

