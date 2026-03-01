terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# ── Artifact Registry Repository ─────────────────────────
resource "google_artifact_registry_repository" "rag_repo" {
  location      = var.region
  repository_id = "rag-mcp"
  description   = "RAG MCP Server Docker images"
  format        = "DOCKER"
}

# ── Cloud Run Service Account ────────────────────────────
resource "google_service_account" "cloud_run_sa" {
  account_id   = "cloud-run-sa"
  display_name = "Cloud Run Service Account"
}

# ── IAM: Vertex AI ───────────────────────────────────────
resource "google_project_iam_member" "cloudrun_aiplatform" {
  project = var.project_id
  role    = "roles/aiplatform.user"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# ── IAM: GCS ─────────────────────────────────────────────
resource "google_project_iam_member" "cloudrun_storage" {
  project = var.project_id
  role    = "roles/storage.objectViewer"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# ── IAM: Secret Manager ──────────────────────────────────
resource "google_project_iam_member" "cloudrun_secret" {
  project = var.project_id
  role    = "roles/secretmanager.secretAccessor"
  member  = "serviceAccount:${google_service_account.cloud_run_sa.email}"
}

# ── Cloud Run Service ─────────────────────────────────────
resource "google_cloud_run_v2_service" "mcp_server" {
  name     = "mcp-server"
  location = var.region

  template {
    service_account = google_service_account.cloud_run_sa.email

    containers {
      image = "${var.region}-docker.pkg.dev/${var.project_id}/rag-mcp/mcp-server:latest"

      ports {
        container_port = 8080
      }

      env {
        name  = "GCP_PROJECT_ID"
        value = var.project_id
      }
      env {
        name  = "GCP_REGION"
        value = var.region
      }
      env {
        name  = "DB_HOST"
        value = var.db_host
      }
      env {
        name  = "DB_NAME"
        value = var.db_name
      }
      env {
        name  = "DB_USER"
        value = var.db_user
      }
      env {
        name = "DB_PASSWORD"
        value_source {
          secret_key_ref {
            secret  = var.db_password_secret_id
            version = "latest"
          }
        }
      }
      env {
        name  = "GCS_BUCKET_NAME"
        value = var.bucket_name
      }
    }
  }

  depends_on = [
    google_artifact_registry_repository.rag_repo,
    google_project_iam_member.cloudrun_secret
  ]
}

# ── Cloud Run: Public Access ──────────────────────────────
resource "google_cloud_run_v2_service_iam_member" "public_access" {
  project  = google_cloud_run_v2_service.mcp_server.project
  location = google_cloud_run_v2_service.mcp_server.location
  name     = google_cloud_run_v2_service.mcp_server.name
  role     = "roles/run.invoker"
  member   = "allUsers"
}
