terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.0"
    }
    null = {
      source  = "hashicorp/null"
      version = "~> 3.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# ── Enable APIs ──────────────────────────────────────────
resource "google_project_service" "apis" {
  for_each = toset([
    "storage.googleapis.com",
    "sqladmin.googleapis.com",
    "aiplatform.googleapis.com",
    "secretmanager.googleapis.com",
    "servicenetworking.googleapis.com",
    "run.googleapis.com",
    "artifactregistry.googleapis.com",
    "iam.googleapis.com"
  ])
  service            = each.key
  disable_on_destroy = false
}

# ── Auto Generate DB Password ────────────────────────────
resource "random_password" "db_password" {
  length  = 16
  special = false
}

# ── Store Password in Secret Manager ────────────────────
resource "google_secret_manager_secret" "db_password" {
  secret_id = "rag-db-password"
  replication {
    auto {}
  }
  depends_on = [google_project_service.apis]
}

resource "google_secret_manager_secret_version" "db_password" {
  secret      = google_secret_manager_secret.db_password.id
  secret_data = random_password.db_password.result
}

# ── GCS Bucket ───────────────────────────────────────────
resource "google_storage_bucket" "pdf_bucket" {
  name          = var.bucket_name
  location      = var.region
  force_destroy = true  // change false to true
  uniform_bucket_level_access = true
}

# ── Cloud SQL Instance ───────────────────────────────────
resource "google_sql_database_instance" "rag_instance" {
  name             = var.db_instance_name
  database_version = "POSTGRES_16"
  region           = var.region
  deletion_protection = false 
  settings {
    tier    = "db-custom-1-3840"
    edition = "ENTERPRISE"

    backup_configuration {
      enabled    = true
      start_time = "02:00"
    }

    ip_configuration {
      authorized_networks {
        value = "0.0.0.0/0"
        name  = "all"
      }
    }
  }

  depends_on = [google_project_service.apis]
}

# ── Database ─────────────────────────────────────────────
resource "google_sql_database" "rag_db" {
  name     = var.db_name
  instance = google_sql_database_instance.rag_instance.name
}

# ── Database User ────────────────────────────────────────
resource "google_sql_user" "rag_user" {
  name     = var.db_user
  instance = google_sql_database_instance.rag_instance.name
  password = random_password.db_password.result
}

# ── Enable pgvector via psql ─────────────────────────────
resource "null_resource" "enable_pgvector" {
  provisioner "local-exec" {
    command = "PGPASSWORD=${random_password.db_password.result} psql -h ${google_sql_database_instance.rag_instance.public_ip_address} -U ${var.db_user} -d ${var.db_name} -c 'CREATE EXTENSION IF NOT EXISTS vector;'"
  }

  depends_on = [
    google_sql_database.rag_db,
    google_sql_user.rag_user
  ]
}