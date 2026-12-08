# Keep an eye on the deployed service, without ever blocking an apply.

terraform {
  required_providers {
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

variable "service_name" {
  description = "The service to deploy. Its health report is health/<name>.json."
  type        = string
  default     = "shop"
}

variable "app_version" {
  description = "The version to deploy."
  type        = string
  default     = "1.4.2"
}

variable "environment" {
  description = "dev, staging or prod."
  type        = string
  default     = "dev"
}

variable "replicas" {
  description = "How many copies of the service to run."
  type        = number
  default     = 2
}

# A stand-in for the deployed service.
resource "terraform_data" "service" {
  input = {
    name        = var.service_name
    version     = var.app_version
    environment = var.environment
    replicas    = var.replicas
  }
}

# TODO: check "service_health"
#       a scoped data "local_file" reading health/<service_name>.json, and two asserts:
#       the report's status is "ok", and its version is var.app_version

# TODO: check "prod_redundancy"
#       in prod, at least 2 replicas (any number is fine elsewhere)

output "service" {
  description = "What was deployed."
  value       = terraform_data.service.output
}
