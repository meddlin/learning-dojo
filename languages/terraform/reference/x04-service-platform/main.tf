# A service platform: one shared platform, and a module instance for every
# enabled service, with per-environment defaults and guard rails.

variable "environment" {
  description = "dev or prod."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be \"dev\" or \"prod\"."
  }
}

variable "services" {
  description = "The services to run, by name. Settings left out take the environment's defaults."
  type = map(object({
    image     = string
    replicas  = optional(number)
    log_level = optional(string)
    port      = optional(number, 8080)
    public    = optional(bool, false)
    enabled   = optional(bool, true)
  }))
}

locals {
  # Settings each environment gives a service that does not choose its own.
  defaults = {
    dev  = { replicas = 1, log_level = "debug" }
    prod = { replicas = 3, log_level = "info" }
  }

  services = {
    for name, s in var.services : name => {
      image     = s.image
      replicas  = coalesce(s.replicas, local.defaults[var.environment].replicas)
      log_level = coalesce(s.log_level, local.defaults[var.environment].log_level)
      port      = s.port
      public    = s.public
    }
    if s.enabled
  }
}

# Stands in for the shared cluster (for example an aws_ecs_cluster) every service runs on.
resource "terraform_data" "platform" {
  input = {
    name        = "platform-${var.environment}"
    environment = var.environment
  }

  lifecycle {
    precondition {
      condition     = var.environment != "prod" || alltrue([for s in values(local.services) : s.replicas >= 2])
      error_message = "In prod every service runs at least 2 replicas."
    }

    precondition {
      condition     = var.environment != "prod" || alltrue([for s in values(local.services) : s.log_level != "debug"])
      error_message = "In prod no service may log at debug level."
    }
  }
}

module "service" {
  source   = "./modules/service"
  for_each = local.services

  name        = each.key
  environment = var.environment
  # Passing the platform's id is the dependency: no depends_on needed.
  platform_id = terraform_data.platform.id
  image       = each.value.image
  replicas    = each.value.replicas
  log_level   = each.value.log_level
  port        = each.value.port
  public      = each.value.public
}

output "settings" {
  description = "What each enabled service runs with, after defaults."
  value       = local.services
}

output "endpoints" {
  description = "Where to reach each service."
  value       = { for name, svc in module.service : name => svc.endpoint }
}

output "total_replicas" {
  description = "Copies running across all services."
  value       = sum(concat([0], [for svc in values(module.service) : svc.replicas]))
}
