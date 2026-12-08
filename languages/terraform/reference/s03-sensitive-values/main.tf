terraform {
  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

variable "db_password" {
  description = "Password for the orders database. Leave it unset to generate one."
  type        = string
  default     = null
  sensitive   = true

  validation {
    condition     = var.db_password == null ? true : length(var.db_password) >= 16
    error_message = "db_password must be at least 16 characters long."
  }
}

resource "random_password" "db" {
  length           = 24
  override_special = "-_.~" # characters that are safe in a URL
}

locals {
  db_password       = coalesce(var.db_password, random_password.db.result)
  connection_string = "postgresql://app:${local.db_password}@db.internal:5432/orders"

  # file() cannot know this is a secret: mark it.
  payments_api_key = sensitive(trimspace(file("${path.module}/payments-api-key.txt")))
}

# A stand-in for a deployment of the application, redone whenever a setting changes.
resource "terraform_data" "app_release" {
  triggers_replace = {
    database_url     = local.connection_string
    payments_api_key = local.payments_api_key
    log_level        = "info"
  }
}

output "password_source" {
  description = "Whether the password was supplied or generated. Says nothing about the password itself."
  value       = nonsensitive(var.db_password == null) ? "generated" : "supplied"
}

output "connection_string" {
  description = "How the application connects to the database."
  value       = local.connection_string
  sensitive   = true
}
