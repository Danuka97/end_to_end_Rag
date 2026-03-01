variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "europe-west4"
}

variable "bucket_name" {
  type = string
}

variable "db_instance_name" {
  type    = string
  default = "rag-instance"
}

variable "db_name" {
  type    = string
  default = "rag_db"
}

variable "db_user" {
  type    = string
  default = "rag_user"
}