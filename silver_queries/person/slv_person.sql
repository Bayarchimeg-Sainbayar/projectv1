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

FROM bronze.person_contacttype AS CT
FROM bronze.person_person AS PERSON
left join bronze.person_emailaddress AS EA on ea.businessentityid = person.businessentityid
left join bronze.person_personphone AS PP on as.pp.businessentityid = person.businessentityid
left join bronze.person_phonenumbertype AS PNT on pnt.phonenumbertypeid = pp.phonenumbertypeid
left join bronze.person_businessentitycontact AS BEC on bec.personid = person.businessentityid
left join bronze.person_contacttype AS CT on ct.contacttypeid = BEC.contacttypeid

