{{ config(materialized='table') }} 

SELECT
    WOR.workorderid                                 AS work_order_id,
    WOR.productid                                   AS product_id,
    WOR.operationsequence                           AS operation_sequence,
    WOR.locationid                                  AS location_id,
    WOR.scheduledstartdate                          AS scheduled_start_date,
    WOR.scheduledenddate                            AS scheduled_end_date,
    WOR.actualstartdate                             AS actual_start_date,
    WOR.actualenddate                               AS actual_end_date,
    WOR.actualresourcehrs                           AS actual_resource_hours,
    WOR.plannedcost                                 AS planned_cost,
    WOR.actualcost                                  AS actual_cost,

    LOC.name                                        AS location_name,
    LOC.costrate                                    AS cost_rate,
    LOC.availability

FROM {{ source('bronze', 'production_workorderrouting') }}  AS WOR
left join {{ source('bronze', 'production_location') }}  AS LOC on LOC.locationid = WOR.locationid