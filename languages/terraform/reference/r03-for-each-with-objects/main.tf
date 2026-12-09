variable "services" {
  description = "Service name => settings."
  type = map(object({
    port    = number
    enabled = optional(bool, true)
  }))
  default = {
    web    = { port = 80 }
    api    = { port = 8080 }
    legacy = { port = 8000, enabled = false }
  }
}

locals {
  enabled_services = { for name, s in var.services : name => s if s.enabled }
}

resource "terraform_data" "service" {
  for_each = local.enabled_services

  input = "${each.key}.internal:${each.value.port}"
}

resource "terraform_data" "health_check" {
  for_each = terraform_data.service

  input = {
    service_id = each.value.id
    url        = "http://${each.value.output}/healthz"
  }
}

output "endpoints" {
  description = "Service name => address."
  value       = { for name, s in terraform_data.service : name => s.output }
}

output "service_ids" {
  description = "Service name => id."
  value       = { for name, s in terraform_data.service : name => s.id }
}

output "health_checks" {
  description = "Service name => health check."
  value       = { for name, h in terraform_data.health_check : name => h.output }
}
