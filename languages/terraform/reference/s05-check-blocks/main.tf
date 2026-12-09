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

check "service_health" {
  # Stands in for an http data source calling https://<service>/health.
  data "local_file" "health" {
    filename = "${path.module}/health/${var.service_name}.json"
  }

  assert {
    condition     = jsondecode(data.local_file.health.content).status == "ok"
    error_message = "${var.service_name} reports status ${jsonencode(jsondecode(data.local_file.health.content).status)}, not \"ok\"."
  }

  assert {
    condition     = jsondecode(data.local_file.health.content).version == var.app_version
    error_message = "${var.service_name} runs version ${jsondecode(data.local_file.health.content).version}, but ${var.app_version} was deployed."
  }
}

check "prod_redundancy" {
  assert {
    condition     = var.environment != "prod" || var.replicas >= 2
    error_message = "prod runs ${var.replicas} replica(s) of ${var.service_name}; it needs at least 2 to survive losing one."
  }
}

output "service" {
  description = "What was deployed."
  value       = terraform_data.service.output
}
