{{ config(materialized='table') }} 
SELECT
    PR.productreviewid                             AS product_review_id,
    PR.productid                                   AS product_id,
    PR.reviewername                                AS reviewer_name,
    PR.reviewdate                                  AS review_date,
    PR.emailaddress                                AS email_address,
    PR.rating,
    PR.comments,
    PR.modifieddate                                AS modified_date
FROM {{ source('bronze', 'production_productreview') }}  AS PR
