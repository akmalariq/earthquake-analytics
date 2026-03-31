# Earthquake Analytics Pipeline

End-to-end data pipeline analyzing global earthquake activity (2015–2025) using the USGS Earthquake Catalog.

Built as the final project for [DataTalks.Club Data Engineering Zoomcamp 2026](https://github.com/DataTalksClub/data-engineering-zoomcamp).

## Problem Description

Earthquakes affect millions of people worldwide — especially in the **Ring of Fire** region (Indonesia, Japan, Philippines, Chile, etc.). This project builds a reproducible pipeline to analyze 10+ years of global earthquake activity, answering questions like:

- How has earthquake frequency changed over time?
- Which countries experience the most major earthquakes?
- What's the distribution of earthquake magnitude and depth?

## Architecture

```
USGS API → Kestra (batch, monthly) → GCS (data lake) → BigQuery (DWH) → dbt (transforms) → Looker Studio
```

| Layer | Technology |
|---|---|
| Infrastructure (IaC) | Terraform |
| Orchestration | Kestra |
| Data Lake | Google Cloud Storage |
| Data Warehouse | BigQuery (partitioned + clustered) |
| Transformations | dbt |
| Dashboard | Looker Studio |

## Dashboard

[View Dashboard](https://lookerstudio.google.com/reporting/8312b457-452d-4256-a34a-da6c348271c6)

- **Tile 1**: Earthquake count per month (2015–2025), filterable by magnitude category
- **Tile 2**: Top countries by earthquake count (mag ≥ 5.0), colored by average magnitude

## Prerequisites

- GCP account with a project and billing enabled
- [Terraform](https://developer.hashicorp.com/terraform/install) installed
- [uv](https://docs.astral.sh/uv/) installed
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed
- GCP service account key JSON → save as `credentials.json` in repo root

## Quickstart

### 1. Clone & configure

```bash
git clone https://github.com/akmalariq/earthquake-analytics
cd earthquake-analytics

# Set your GCP project ID and bucket name
export GCP_PROJECT_ID=your-project-id
export GCS_BUCKET=earthquake-analytics-${GCP_PROJECT_ID}
export GOOGLE_APPLICATION_CREDENTIALS=./credentials.json
```

### 2. Provision GCP infrastructure

```bash
make tf-init
make tf-apply GCP_PROJECT_ID=$GCP_PROJECT_ID
```

This creates:
- GCS bucket: `earthquake-analytics-{project_id}`
- BigQuery dataset: `earthquakes`
- Service account with GCS + BigQuery permissions

### 3. Backfill historical data (2015–2025)

```bash
make install
make backfill GCS_BUCKET=$GCS_BUCKET
```

Fetches ~500K earthquake events from the USGS API and uploads as monthly parquet files to GCS.

### 4. Set up BigQuery tables

Open [bigquery/setup.sql](bigquery/setup.sql) in the BigQuery console, replace `YOUR_PROJECT_ID` and `YOUR_BUCKET_NAME`, and run all statements. This creates:
- External table pointing at GCS parquet files
- Materialized table partitioned by month + clustered by `mag_category`, `region`

### 5. Start Kestra (scheduled ingestion)

```bash
make kestra-up
```

Open `http://localhost:8080`, go to Flows, and import [kestra/flows/earthquake_ingest.yml](kestra/flows/earthquake_ingest.yml). The flow runs automatically on the 2nd of each month. Set `GCS_BUCKET` as a Kestra secret.

### 6. Run dbt transformations

```bash
make dbt-install
export GCP_PROJECT_ID=your-project-id
make dbt-run
make dbt-test
```

Creates:
- `staging.stg_earthquakes` — cleaned source data
- `intermediate.int_earthquakes_enriched` — with country, mag_category, depth_category
- `marts.fct_earthquakes` — final fact table (partitioned + clustered)
- `marts.agg_monthly_stats` — pre-aggregated for dashboard performance

### 7. Build the dashboard

1. Open [Looker Studio](https://lookerstudio.google.com)
2. Add BigQuery data source → `earthquakes.marts.agg_monthly_stats`
3. Create Tile 1: Line chart — `year_month` (X) vs `event_count` (Y), filter by `mag_category`
4. Add BigQuery data source → `earthquakes.marts.fct_earthquakes`
5. Create Tile 2: Bar chart — `country` (X) vs `COUNT` (Y) where `magnitude >= 5.0`

## Project Structure

```
earthquake-analytics/
├── terraform/          # GCP infrastructure (IaC)
├── kestra/             # Orchestration (Docker Compose + flow YAML)
├── ingestion/          # Python ingestion script (USGS API → GCS)
├── bigquery/           # DDL for external + materialized tables
├── dbt/                # Data transformations (staging → intermediate → marts)
└── Makefile            # Convenience commands
```

## Data Source

[USGS Earthquake Catalog](https://earthquake.usgs.gov/fdsnws/event/1/) — public domain, no API key required.
Coverage: global, 2015–2025, magnitude ≥ 1.0, ~500K events.
