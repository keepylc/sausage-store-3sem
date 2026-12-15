# ==================================
# Terraform & Provider Configuration
# ==================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    yandex = {
      source = "yandex-cloud/yandex"
    }
  }

  # Addresses and credentials are supplied via TF_HTTP_* environment
  # variables (GitLab-managed Terraform state).
  backend "http" {
    lock_method   = "POST"
    unlock_method = "DELETE"
  }
}

# CI exports YC_SERVICE_ACCOUNT_KEY_FILE from AUTHORIZED_KEY.
provider "yandex" {
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = var.zone
}
