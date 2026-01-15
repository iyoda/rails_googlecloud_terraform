# Cloud SQL PostgreSQL instance

# Generate random password for database
resource "random_password" "db_password" {
  length  = 32
  special = false
}

# Cloud SQL instance
resource "google_sql_database_instance" "main" {
  name             = "${var.app_name}-db"
  database_version = "POSTGRES_15"
  region           = var.region

  settings {
    tier = var.db_tier

    # Enable deletion protection in production
    deletion_protection_enabled = false

    backup_configuration {
      enabled = false # Disable for learning to reduce costs
    }

    ip_configuration {
      ipv4_enabled = true
      # Allow Cloud Run to connect via public IP
      authorized_networks {
        name  = "allow-all"
        value = "0.0.0.0/0"
      }
    }
  }

  deletion_protection = false # Allow terraform destroy

  depends_on = [google_project_service.apis]
}

# Database
resource "google_sql_database" "app" {
  name     = "${var.app_name}-production"
  instance = google_sql_database_instance.main.name
}

# Database user
resource "google_sql_user" "app" {
  name     = "rails"
  instance = google_sql_database_instance.main.name
  password = random_password.db_password.result
}
