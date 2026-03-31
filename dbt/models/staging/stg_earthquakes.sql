-- Staging: clean and cast raw earthquake data from BigQuery materialized table
-- Source: earthquakes.earthquakes (created by bigquery/setup.sql)

{{ config(materialized='view') }}

SELECT
    event_id,
    event_time,
    event_date,
    latitude,
    longitude,
    depth_km,
    magnitude,
    mag_type,
    mag_category,
    place,
    region,
    depth_category,
    event_type
FROM {{ source('earthquakes', 'earthquakes') }}
WHERE
    event_type = 'earthquake'
    AND magnitude IS NOT NULL
    AND magnitude >= 1.0
