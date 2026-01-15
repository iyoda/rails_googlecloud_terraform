# Artifact Registry for Docker images

resource "google_artifact_registry_repository" "app" {
  location      = var.region
  repository_id = var.app_name
  description   = "Docker repository for Rails app"
  format        = "DOCKER"

  depends_on = [google_project_service.apis]
}
