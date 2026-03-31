variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" {
  description = "GCP region"
  type        = string
  default     = "asia-southeast1"
}

variable "credentials_file" {
  description = "Path to GCP service account key JSON"
  type        = string
  default     = "../earthquake-analytics-491907-83f05ab33d6d.json"
}
