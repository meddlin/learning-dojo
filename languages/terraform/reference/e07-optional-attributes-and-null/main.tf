variable "service" {
  description = "A service's settings. Only name is required."
  type = object({
    name     = string
    port     = optional(number, 8080)
    replicas = optional(number, 2)
    public   = optional(bool, false)
    owner    = optional(string)
    tags     = optional(map(string), {})
    health_check = optional(object({
      path     = optional(string, "/healthz")
      interval = optional(number, 30)
    }), {})
  })
  default = { name = "cart" }

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.service.name))
    error_message = "service.name must start with a lower-case letter and contain only lower-case letters, digits and hyphens."
  }
}

variable "log_retention_days" {
  description = "How long to keep logs. null means the default."
  type        = number
  default     = 30
  nullable    = false
}

variable "raw_settings" {
  description = "Settings decoded from a team's YAML file. Any shape."
  type        = any
  default     = {}
}

locals {
  s = var.service
}

output "settings" {
  value = var.service
}

output "summary" {
  value = "${local.s.name}: ${local.s.replicas} replicas on port ${local.s.port}, ${local.s.public ? "public" : "internal"}, checked every ${local.s.health_check.interval}s"
}

output "health_check_url" {
  value = "http://${local.s.name}.internal:${local.s.port}${local.s.health_check.path}"
}

output "owner" {
  value = coalesce(local.s.owner, "platform")
}

output "cost_centre" {
  value = lookup(local.s.tags, "cost-centre", "shared")
}

output "db_port" {
  value = try(var.raw_settings.database.port, 5432)
}

output "log_retention_days" {
  value = var.log_retention_days
}
