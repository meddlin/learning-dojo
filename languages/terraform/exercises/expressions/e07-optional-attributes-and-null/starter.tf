# Optional attributes and null: a settings object with sensible defaults.

variable "service" {
  description = "A service's settings. Only name is required."
  type = object({
    name = string
    # TODO: port, replicas, public, owner, tags and health_check, all optional
  })
  default = { name = "cart" }

  # TODO: a validation block: name must be lower-case letters, digits and hyphens
}

variable "log_retention_days" {
  description = "How long to keep logs. null means the default."
  type        = number
  default     = 30
  # TODO: make null mean "use the default"
}

variable "raw_settings" {
  description = "Settings decoded from a team's YAML file. Any shape."
  type        = any
  default     = {}
}

output "settings" {
  value = null # TODO: var.service, with its defaults filled in
}

output "summary" {
  value = null # TODO: "cart: 2 replicas on port 8080, internal, checked every 30s"
}

output "health_check_url" {
  value = null # TODO: "http://cart.internal:8080/healthz"
}

output "owner" {
  value = null # TODO: the owner, or "platform"
}

output "cost_centre" {
  value = null # TODO: the cost-centre tag, or "shared"
}

output "db_port" {
  value = null # TODO: raw_settings.database.port, or 5432
}

output "log_retention_days" {
  value = null # TODO: the variable's value
}
