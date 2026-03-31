-- Mart: final fact table used for dashboard drill-down

{{ config(
    materialized='table',
    partition_by={
        "field": "event_date",
        "data_type": "date",
        "granularity": "month"
    },
    cluster_by=["country", "mag_category"]
) }}

SELECT
    event_id,
    event_time,
    event_date,
    event_year,
    event_month,
    year_month,
    latitude,
    longitude,
    depth_km,
    depth_category,
    magnitude,
    mag_type,
    mag_category,
    place,
    country,
    is_ring_of_fire
FROM {{ ref('int_earthquakes_enriched') }}
