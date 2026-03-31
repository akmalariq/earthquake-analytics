terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  credentials = file(var.credentials_file)
  project     = var.project_id
  region      = var.region
}

# GCS bucket — data lake
resource "google_storage_bucket" "data_lake" {
  name          = "eq-analytics-${var.project_id}"
  location      = var.region
  force_destroy = true

  lifecycle_rule {
    condition { age = 90 }
    action { type = "Delete" }
  }
}

# BigQuery dataset
resource "google_bigquery_dataset" "earthquakes" {
  dataset_id  = "earthquakes"
  location    = var.region
  description = "USGS Global Earthquake Catalog — DE Zoomcamp 2026 project"
}

# Service account for ingestion
resource "google_service_account" "pipeline" {
  account_id   = "earthquake-pipeline"
  display_name = "Earthquake Analytics Pipeline"
}

resource "google_project_iam_member" "pipeline_gcs" {
  project = var.project_id
  role    = "roles/storage.objectAdmin"
  member  = "serviceAccount:${google_service_account.pipeline.email}"
}

resource "google_project_iam_member" "pipeline_bq" {
  project = var.project_id
  role    = "roles/bigquery.dataEditor"
  member  = "serviceAccount:${google_service_account.pipeline.email}"
}

resource "google_project_iam_member" "pipeline_bq_job" {
  project = var.project_id
  role    = "roles/bigquery.jobUser"
  member  = "serviceAccount:${google_service_account.pipeline.email}"
}
