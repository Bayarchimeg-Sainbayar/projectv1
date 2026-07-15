SELECT
    EDH.businessentityid                            AS employee_id,
    EDH.departmentid                                AS department_id,
    EDH.shiftid                                     AS shift_id,
    EDH.startdate                                   AS start_date,
    EDH.enddate                                     AS end_date,
    EDH.enddate IS NULL                             AS is_current,
    EDH.modifieddate                                AS modified_date,

    SHIFT.name                                        AS shift_name,
    SHIFT.starttime                                   AS start_time,
    SHIFT.endtime                                     AS end_time,

    DEPT.name                                        AS department_name,
    DEPT.groupname                                   AS dep_group_name
    
FROM bronze.humanresources_employeedepartmenthistory AS EDH
left join bronze.humanresources_shift AS SHIFT on EDH.shiftid = shift.shiftid
left join bronze.humanresources_department AS DEPT on dept.departmentid = edh.departmentid
