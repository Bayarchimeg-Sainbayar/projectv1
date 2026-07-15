{{
    config(
        materialized='table',
        engine='MergeTree()',
        order_by='(country_region_code, state_province_id)'
    )
}}

-- Gold: customer revenue by geography (country / state-province).
-- Grain: one row per (country_region_code, state_province_id).
--
-- A MULTI-HOP rollup: order -> customer -> entity address -> state -> country.
-- slv_person_business_entity_address fans out ~5x (Home / Main Office / Shipping
-- per entity), so it is collapsed to ONE address per entity with argMax
-- (preferring Main Office) BEFORE joining. Joining the raw address table would
-- multiply every order - the Session 13 fan-out lesson, three hops deep.
--   product_revenue = sum(header.subtotal)            (reconciles to silver)
--
-- Entity choice matters: a reseller customer carries BOTH a store_id and a
-- person_id (the store contact). Geography is the STORE's location, so we map
-- coalesce(store_id, person_id). Mapping person-first instead sends ~73% of
-- revenue to 'Unknown' (the contact persons have no state on file).
--
-- Orders whose customer cannot be mapped to a state fall into a single
-- (XX / Unknown) bucket, so the revenue total still reconciles.

WITH entity_geo AS (
    SELECT
        business_entity_id,
        argMax(
            state_province_id,
            if(address_type_name = 'Main Office', 2, if(address_type_name = 'Shipping', 0, 1))
        ) AS geo_state_province_id
    FROM {{ ref('slv_person_businessentityaddress') }}
    WHERE state_province_id IS NOT NULL
    GROUP BY business_entity_id
)

SELECT
    coalesce(spv.country_region_code, 'XX')              AS country_region_code,
    coalesce(cr.country_region_name, 'Unknown')          AS country_region_name,
    ifNull(g.geo_state_province_id, 0)                   AS state_province_id,
    coalesce(spv.state_province_name, 'Unknown')         AS state_province_name,

    uniqExact(h.customer_id)                             AS customer_count,
    count()                                              AS order_count,
    round(sum(ifNull(h.subtotal, 0)), 2)                 AS product_revenue,
    round(sum(ifNull(h.total_due, 0)), 2)                AS total_invoiced,
    round(avg(ifNull(h.total_due, 0)), 2)                AS avg_order_value
FROM {{ ref('slv_sales_sales_order_header') }} AS h
LEFT JOIN {{ ref('slv_sales_customer') }} AS c
    ON h.customer_id = c.customer_id
LEFT JOIN entity_geo AS g
    ON coalesce(c.store_id, c.person_id) = g.business_entity_id
LEFT JOIN {{ ref('slv_person_state_province') }} AS spv
    ON g.geo_state_province_id = spv.state_province_id
LEFT JOIN {{ ref('slv_person_countryregion') }} AS cr
    ON spv.country_region_code = cr.country_region_code
WHERE h.order_date IS NOT NULL
GROUP BY
    country_region_code,
    country_region_name,
    state_province_id,
    state_province_name
