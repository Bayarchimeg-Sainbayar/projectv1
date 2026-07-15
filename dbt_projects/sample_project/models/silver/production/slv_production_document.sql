{{ config(materialized='table') }} 
SELECT
    DOC.documentnode                                AS document_node,
    DOC.documentlevel                               AS document_level,
    DOC.title,
    DOC.owner                                       AS owner_employee_id,
    DOC.folderflag                                  AS is_folder,
    DOC.filename                                    AS file_name,
    DOC.fileextension                               AS file_extension,
    DOC.revision,
    DOC.changenumber                                AS change_number,
    CASE DOC.status
        WHEN 1 THEN 'Pending Approval'
        WHEN 2 THEN 'Approved'
        WHEN 3 THEN 'Obsolete'
        ELSE CAST(DOC.status AS String)
    END                                         AS status,
    DOC.documentsummary                             AS document_summary,
    DOC.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_document') }}  AS DOC