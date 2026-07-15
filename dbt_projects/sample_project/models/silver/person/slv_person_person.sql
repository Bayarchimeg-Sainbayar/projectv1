{{ config(materialized='table') }} 
SELECT
    PERSON.businessentityid                            AS person_id,
    CASE PERSON.persontype
        WHEN 'EM' THEN 'Employee'
        WHEN 'SP' THEN 'Sales Person'
        WHEN 'SC' THEN 'Store Contact'
        WHEN 'IN' THEN 'Individual Customer'
        WHEN 'VC' THEN 'Vendor Contact'
        WHEN 'GC' THEN 'General Contact'
        ELSE PERSON.persontype
    END                                         AS person_type,
    PERSON.title,
    PERSON.firstname                                   AS first_name,
    PERSON.middlename                                  AS middle_name,
    PERSON.lastname                                    AS last_name,
    PERSON.suffix,
    CASE PERSON.emailpromotion
        WHEN 0 THEN 'No Promotions'
        WHEN 1 THEN 'Adventureworks Only'
        WHEN 2 THEN 'All Promotions'
        ELSE CAST(PERSON.emailpromotion AS String)
    END                                         AS email_promotion,
    PERSON.modifieddate                                AS modified_date,

    EA.emailaddressid                              AS email_address_id,
    EA.emailaddress                                AS email_address,
    PP.phonenumber                                 AS phone_number,
    PNT.name                                        AS phone_number_type_name,
    CT.name                                        AS contact_type_name

FROM {{ source('bronze', 'person_person') }}  AS PERSON
left join {{ source('bronze', 'person_emailaddress') }}  AS EA on EA.businessentityid = PERSON.businessentityid
left join {{ source('bronze', 'person_personphone') }}  AS PP on PP.businessentityid = PERSON.businessentityid
left join {{ source('bronze', 'person_phonenumbertype') }}  AS PNT on PNT.phonenumbertypeid = PP.phonenumbertypeid
left join {{ source('bronze', 'person_businessentitycontact') }}  AS BEC on BEC.personid = PERSON.businessentityid
left join {{ source('bronze', 'person_contacttype') }}  AS CT on CT.contacttypeid = BEC.contacttypeid
