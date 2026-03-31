-- Intermediate: enrich with normalized region names and time dimensions

{{ config(materialized='view') }}

WITH base AS (
    SELECT * FROM {{ ref('stg_earthquakes') }}
),

enriched AS (
    SELECT
        event_id,
        event_time,
        event_date,
        EXTRACT(YEAR  FROM event_date) AS event_year,
        EXTRACT(MONTH FROM event_date) AS event_month,
        FORMAT_DATE('%Y-%m', event_date) AS year_month,

        latitude,
        longitude,
        depth_km,
        depth_category,
        magnitude,
        mag_type,
        mag_category,
        place,

        -- Normalize region to country/area level
        CASE
            WHEN region LIKE '%Indonesia%'          THEN 'Indonesia'
            WHEN region LIKE '%Japan%'              THEN 'Japan'
            WHEN region LIKE '%Chile%'              THEN 'Chile'
            WHEN region LIKE '%Philippines%'        THEN 'Philippines'
            WHEN region LIKE '%Papua New Guinea%'   THEN 'Papua New Guinea'
            WHEN region LIKE '%New Zealand%'        THEN 'New Zealand'
            WHEN region LIKE '%Alaska%'             THEN 'Alaska (USA)'
            WHEN region LIKE '%California%'         THEN 'California (USA)'
            WHEN region LIKE '%Mexico%'             THEN 'Mexico'
            WHEN region LIKE '%Peru%'               THEN 'Peru'
            WHEN region LIKE '%Turkey%'             THEN 'Turkey'
            WHEN region LIKE '%Iran%'               THEN 'Iran'
            WHEN region LIKE '%Greece%'             THEN 'Greece'
            WHEN region LIKE '%Italy%'              THEN 'Italy'
            ELSE COALESCE(region, 'Other')
        END AS country,

        -- Is this in the Ring of Fire?
        CASE
            WHEN region LIKE ANY ('%Indonesia%', '%Japan%', '%Philippines%',
                                  '%Papua New Guinea%', '%New Zealand%',
                                  '%Alaska%', '%California%', '%Chile%',
                                  '%Peru%', '%Mexico%')
            THEN TRUE ELSE FALSE
        END AS is_ring_of_fire

    FROM base
)

SELECT * FROM enriched
