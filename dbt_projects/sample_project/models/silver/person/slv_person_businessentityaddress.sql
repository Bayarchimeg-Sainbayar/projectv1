{{ config(materialized='table') }} 

SELECT
    BEA.businessentityid                            AS business_entity_id,
    BEA.addressid                                   AS address_id,
    BEA.addresstypeid                               AS address_type_id,

    ADDR.addressline1                                AS address_line1,
    ADDR.addressline2                                AS address_line2,
    ADDR.city,
    ADDR.stateprovinceid                             AS state_province_id,
    ADDR.postalcode                                  AS postal_code,

    AT.name                                        AS address_type_name

FROM {{ source('bronze', 'person_businessentityaddress') }} AS BEA
left join {{ source('bronze', 'person_address') }}  AS ADDR on ADDR.addressid = BEA.addressid
left join {{ source('bronze', 'person_addresstype') }}  as AT on AT.addresstypeid = BEA.addresstypeid