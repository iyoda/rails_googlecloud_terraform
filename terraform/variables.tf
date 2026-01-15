# Variable definitions

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "region" {
  description = "GCP Region"
  type        = string
  default     = "asia-northeast1" # Tokyo
}

variable "app_name" {
  description = "Application name"
  type        = string
  default     = "rails-task-app"
}

variable "db_tier" {
  description = "Cloud SQL instance tier"
  type        = string
  default     = "db-f1-micro" # Smallest instance for learning
}
