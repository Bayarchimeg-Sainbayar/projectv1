{{ config(materialized='table') }} 
SELECT
    WO.workorderid                                 AS work_order_id,
    WO.productid                                   AS product_id,
    WO.orderqty                                    AS order_quantity,
    WO.stockedqty                                  AS stocked_quantity,
    WO.scrappedqty                                 AS scrapped_quantity,
    WO.startdate                                   AS start_date,
    WO.enddate                                     AS end_date,
    WO.duedate                                     AS due_date,
    WO.scrapreasonid                               AS scrap_reason_id,
    WO.enddate IS NOT NULL                         AS is_complete,
    SR.name                                        AS scrap_reason

FROM {{ source('bronze', 'production_workorder') }}  AS WO
left join {{ source('bronze', 'production_scrapreason') }}  AS SR on SR.scrapreasonid = WO.scrapreasonid
