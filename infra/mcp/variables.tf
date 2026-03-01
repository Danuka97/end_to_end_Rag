variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "europe-west4"
}

variable "db_host" {
  type        = string
  description = "Public IP of the Cloud SQL instance (from base infra output)"
}

variable "db_name" {
  type    = string
  default = "rag_db"
}

variable "db_user" {
  type    = string
  default = "rag_user"
}

variable "db_password_secret_id" {
  type        = string
  description = "Secret Manager secret ID for the DB password (from base infra output)"
}

variable "bucket_name" {
  type        = string
  description = "GCS bucket name (from base infra output)"
}
