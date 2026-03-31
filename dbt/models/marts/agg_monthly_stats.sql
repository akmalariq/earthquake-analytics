-- Mart: monthly aggregated stats for dashboard tile 1 (temporal trend)

{{ config(materialized='table') }}

SELECT
    year_month,
    DATE(event_year, event_month, 1)  AS month_date,
    event_year,
    event_month,
    country,
    mag_category,
    is_ring_of_fire,
    COUNT(*)                          AS event_count,
    ROUND(AVG(magnitude), 2)          AS avg_magnitude,
    ROUND(MAX(magnitude), 2)          AS max_magnitude,
    COUNTIF(magnitude >= 5.0)         AS strong_plus_count,
    COUNTIF(magnitude >= 6.0)         AS major_plus_count,
    COUNTIF(magnitude >= 7.0)         AS great_count
FROM {{ ref('int_earthquakes_enriched') }}
GROUP BY 1, 2, 3, 4, 5, 6, 7
ORDER BY year_month, country
