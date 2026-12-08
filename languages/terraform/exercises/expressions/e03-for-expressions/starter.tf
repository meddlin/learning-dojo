# For expressions: build new collections from existing ones.

variable "users" {
  description = "Usernames."
  type        = list(string)
  default     = ["ada", "grace", "linus"]
}

variable "hosts" {
  description = "Host names, in the order their addresses are handed out."
  type        = list(string)
  default     = ["web-1", "web-2", "web-3"]
}

variable "settings" {
  description = "Application settings, by name."
  type        = map(string)
  default = {
    log_level = "info"
    db_host   = "db.internal"
    cache_ttl = "300"
  }
}

variable "services" {
  description = "Services, by name."
  type = map(object({
    port   = number
    team   = string
    public = bool
  }))
  default = {
    api     = { port = 8080, team = "payments", public = true }
    web     = { port = 443, team = "frontend", public = true }
    worker  = { port = 9000, team = "payments", public = false }
    metrics = { port = 9100, team = "platform", public = false }
  }
}

output "emails" {
  value = null # TODO: ["ada@example.com", ...]
}

output "host_ips" {
  value = null # TODO: { "web-1" = "10.0.1.10", ... }
}

output "env_vars" {
  value = null # TODO: { APP_CACHE_TTL = "300", ... }
}

output "public_ports" {
  value = null # TODO: [8080, 443]
}

output "service_by_port" {
  value = null # TODO: { "443" = "web", ... }
}

output "services_by_team" {
  value = null # TODO: { frontend = ["web"], payments = ["api", "worker"], ... }
}
