{{ config(materialized='table') }} 

SELECT
    BOM.billofmaterialsid                           AS bill_of_materials_id,
    BOM.productassemblyid                           AS product_assembly_id,
    BOM.componentid                                 AS component_id,
    BOM.startdate                                   AS start_date,
    BOM.enddate                                     AS end_date,
    BOM.enddate IS NULL                             AS is_active,
    BOM.unitmeasurecode                             AS unit_measure_code,
    BOM.bomlevel                                    AS bom_level,
    BOM.perassemblyqty                              AS per_assembly_quantity,
    UM.name                                        AS unit_measure_name

FROM {{ source('bronze', 'production_billofmaterials') }}  AS BOM
left join {{ source('bronze', 'production_unitmeasure') }}  AS UM on UM.unitmeasurecode = BOM.unitmeasurecode
