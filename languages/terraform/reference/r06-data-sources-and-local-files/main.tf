terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "config_file" {
  description = "Which file in config/ to read."
  type        = string
  default     = "app.json"
}

# Read: the file belongs to someone else; Terraform only looks at it.
data "local_file" "config" {
  filename = "${path.module}/config/${var.config_file}"
}

locals {
  config = jsondecode(data.local_file.config.content)
}

# Manage: Terraform creates this file, replaces it when the content changes, and deletes it on destroy.
resource "local_file" "env_file" {
  filename = "${path.module}/generated/${local.config.name}.env"
  content  = <<-EOT
    APP_NAME=${local.config.name}
    APP_VERSION=${local.config.version}
    APP_PORT=${local.config.port}
    APP_FEATURES=${join(",", local.config.features)}
  EOT
}

output "app_name" {
  description = "The application's name, from the config file."
  value       = local.config.name
}

output "port" {
  description = "The port, as a number."
  value       = local.config.port
}

output "features" {
  description = "Enabled features, in file order."
  value       = local.config.features
}

output "config_sha256" {
  description = "SHA-256 checksum of the config file, as the data source reports it."
  value       = data.local_file.config.content_sha256
}

output "env_file" {
  description = "Path of the generated env file."
  value       = local_file.env_file.filename
}
