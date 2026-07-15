{{ config(materialized='table') }} 
SELECT
    SPO.specialofferid                              AS special_offer_id,
    SPO.description,
    SPO.discountpct                                 AS discount_percent,
    SPO.type                                        AS offer_type,
    SPO.category,
    SPO.startdate                                   AS start_date,
    SPO.enddate                                     AS end_date,
    now() BETWEEN SPO.startdate AND SPO.enddate         AS is_active,
    SPO.minqty                                      AS min_quantity,
    SPO.maxqty                                      AS max_quantity,

    SPOP.productid                                   AS product_id

FROM {{ source('bronze', 'sales_specialoffer') }} AS SPO
left join {{ source('bronze', 'sales_specialofferproduct') }} AS SPOP on SPOP.specialofferid = SPO.specialofferid
