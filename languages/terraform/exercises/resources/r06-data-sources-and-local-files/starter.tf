# Data sources read; resources manage.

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

# TODO: data "local_file" "config" reading "${path.module}/config/${var.config_file}"

# TODO: a local with the decoded JSON

# TODO: resource "local_file" "env_file" writing "${path.module}/generated/<name>.env"
#       APP_NAME=...
#       APP_VERSION=...
#       APP_PORT=...
#       APP_FEATURES=a,b,c

output "app_name" {
  description = "The application's name, from the config file."
  value       = null # TODO
}

output "port" {
  description = "The port, as a number."
  value       = null # TODO
}

output "features" {
  description = "Enabled features, in file order."
  value       = null # TODO
}

output "config_sha256" {
  description = "SHA-256 checksum of the config file, as the data source reports it."
  value       = null # TODO
}

output "env_file" {
  description = "Path of the generated env file."
  value       = null # TODO
}
