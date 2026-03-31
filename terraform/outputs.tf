output "bucket_name" {
  value = google_storage_bucket.data_lake.name
}

output "bigquery_dataset" {
  value = google_bigquery_dataset.earthquakes.dataset_id
}

output "service_account_email" {
  value = google_service_account.pipeline.email
}
