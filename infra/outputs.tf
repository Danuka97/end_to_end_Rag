output "bucket_name" {
  value = google_storage_bucket.pdf_bucket.name
}

output "db_public_ip" {
  value = google_sql_database_instance.rag_instance.public_ip_address
}

output "db_connection_name" {
  value = google_sql_database_instance.rag_instance.connection_name
}

output "db_password" {
  value     = random_password.db_password.result
  sensitive = true
}

output "db_password_secret_id" {
  value = google_secret_manager_secret.db_password.secret_id
}