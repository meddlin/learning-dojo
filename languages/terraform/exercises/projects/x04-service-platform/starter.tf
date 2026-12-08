# Service platform: one shared platform, and one module instance per enabled service.
# The module is in modules/service/main.tf; your values are in terraform.tfvars.

variable "environment" {
  description = "dev or prod."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be \"dev\" or \"prod\"."
  }
}

# TODO: variable "services": a map of objects with image (required), replicas and
#       log_level (optional, no default), port (optional, 8080), public (optional,
#       false) and enabled (optional, true)

locals {
  # Settings each environment gives a service that does not choose its own.
  defaults = {
    dev  = { replicas = 1, log_level = "debug" }
    prod = { replicas = 3, log_level = "info" }
  }

  # TODO: services: the enabled services, each { image, replicas, log_level, port, public }
  #       with the environment's defaults filled in
}

# Stands in for the shared cluster (for example an aws_ecs_cluster) every service runs on.
resource "terraform_data" "platform" {
  input = {
    name        = "platform-${var.environment}"
    environment = var.environment
  }

  # TODO: lifecycle: a precondition for each of the two prod rules
}

# TODO: module "service" (source "./modules/service"), one instance per enabled service

output "settings" {
  description = "What each enabled service runs with, after defaults."
  value       = null # TODO
}

output "endpoints" {
  description = "Where to reach each service."
  value       = null # TODO
}

output "total_replicas" {
  description = "Copies running across all services."
  value       = null # TODO
}
