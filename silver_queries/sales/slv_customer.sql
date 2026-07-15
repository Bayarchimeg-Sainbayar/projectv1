SELECT
    CUST.customerid                                  AS customer_id,
    CUST.personid                                    AS person_id,
    CUST.storeid                                     AS store_id,
    CUST.territoryid                                 AS territory_id,
    CUST.accountnumber                               AS account_number,
    CUST.modifieddate                                AS modified_date
FROM bronze.sales_customer AS CUST
