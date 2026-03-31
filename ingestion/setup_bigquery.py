"""Creates the partitioned + clustered BigQuery table from the external table."""

from google.cloud import bigquery

PROJECT = "earthquake-analytics-491907"
client = bigquery.Client(project=PROJECT)

sql = """
CREATE OR REPLACE TABLE `earthquake-analytics-491907.earthquakes.earthquakes`
PARTITION BY DATE_TRUNC(event_date, MONTH)
CLUSTER BY mag_category, region
AS
SELECT
  time                                                        AS event_time,
  DATE(time)                                                  AS event_date,
  latitude,
  longitude,
  depth                                                       AS depth_km,
  mag                                                         AS magnitude,
  magType                                                     AS mag_type,
  place,
  type                                                        AS event_type,
  net,
  id                                                          AS event_id,

  CASE
    WHEN mag < 3.0 THEN 'Minor'
    WHEN mag < 4.0 THEN 'Light'
    WHEN mag < 5.0 THEN 'Moderate'
    WHEN mag < 6.0 THEN 'Strong'
    WHEN mag < 7.0 THEN 'Major'
    ELSE 'Great'
  END AS mag_category,

  TRIM(REGEXP_EXTRACT(place, r',\s*(.+)$')) AS region,

  CASE
    WHEN depth < 70  THEN 'Shallow'
    WHEN depth < 300 THEN 'Intermediate'
    ELSE 'Deep'
  END AS depth_category

FROM `earthquake-analytics-491907.earthquakes.raw_earthquakes`
WHERE type = 'earthquake'
  AND mag IS NOT NULL
"""

print("Creating partitioned+clustered table...")
client.query(sql).result()
print("Done!")

row = list(client.query("""
    SELECT COUNT(*) AS n, MIN(event_date) AS min_d, MAX(event_date) AS max_d
    FROM `earthquake-analytics-491907.earthquakes.earthquakes`
""").result())[0]
print(f"Rows: {row.n:,}  |  Range: {row.min_d} → {row.max_d}")
