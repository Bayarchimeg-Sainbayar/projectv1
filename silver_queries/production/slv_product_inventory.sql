SELECT
    PI.productid                                   AS product_id,
    PI.locationid                                  AS location_id,
    PI.shelf,
    PI.bin,
    PI.quantity,
    LOC.name                                        AS location_name,
    LOC.costrate                                    AS cost_rate,
    LOC.availability
FROM bronze.production_productinventory AS PI
left join bronze.production_location AS LOC on loc.locationid = pi.locationid
