-- Run these in order after Terraform has provisioned the GCS bucket and BigQuery dataset.
-- Replace YOUR_PROJECT_ID and YOUR_BUCKET_NAME with your actual values.

-- 1. External table pointing at the raw GCS parquet files
CREATE OR REPLACE EXTERNAL TABLE `YOUR_PROJECT_ID.earthquakes.raw_earthquakes`
OPTIONS (
  format = 'PARQUET',
  uris = ['gs://YOUR_BUCKET_NAME/raw/*/*.parquet']
);

-- 2. Verify the external table
SELECT COUNT(*) AS total_events FROM `YOUR_PROJECT_ID.earthquakes.raw_earthquakes`;

-- 3. Materialized table: partitioned by month, clustered by region + mag category
CREATE OR REPLACE TABLE `YOUR_PROJECT_ID.earthquakes.earthquakes`
PARTITION BY DATE_TRUNC(event_date, MONTH)
CLUSTER BY mag_category, region
AS
SELECT
  PARSE_TIMESTAMP('%Y-%m-%dT%H:%M:%S%.%fZ', time)           AS event_time,
  DATE(PARSE_TIMESTAMP('%Y-%m-%dT%H:%M:%S%.%fZ', time))      AS event_date,
  CAST(latitude  AS FLOAT64)                                  AS latitude,
  CAST(longitude AS FLOAT64)                                  AS longitude,
  CAST(depth     AS FLOAT64)                                  AS depth_km,
  CAST(mag       AS FLOAT64)                                  AS magnitude,
  magType                                                      AS mag_type,
  place,
  type                                                         AS event_type,
  net,
  id                                                           AS event_id,

  -- Magnitude category
  CASE
    WHEN CAST(mag AS FLOAT64) < 3.0 THEN 'Minor'
    WHEN CAST(mag AS FLOAT64) < 4.0 THEN 'Light'
    WHEN CAST(mag AS FLOAT64) < 5.0 THEN 'Moderate'
    WHEN CAST(mag AS FLOAT64) < 6.0 THEN 'Strong'
    WHEN CAST(mag AS FLOAT64) < 7.0 THEN 'Major'
    ELSE 'Great'
  END AS mag_category,

  -- Region: last part of the place string (e.g., "10km NE of Hilo, Hawaii" → "Hawaii")
  TRIM(REGEXP_EXTRACT(place, r',\s*(.+)'))                    AS region,

  -- Depth category
  CASE
    WHEN CAST(depth AS FLOAT64) < 70  THEN 'Shallow'
    WHEN CAST(depth AS FLOAT64) < 300 THEN 'Intermediate'
    ELSE 'Deep'
  END AS depth_category

FROM `YOUR_PROJECT_ID.earthquakes.raw_earthquakes`
WHERE type = 'earthquake';

-- 4. Quick sanity check
SELECT
  mag_category,
  COUNT(*) AS event_count,
  ROUND(AVG(magnitude), 2) AS avg_mag
FROM `YOUR_PROJECT_ID.earthquakes.earthquakes`
GROUP BY 1
ORDER BY avg_mag DESC;
