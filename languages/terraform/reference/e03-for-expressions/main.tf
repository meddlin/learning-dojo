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
  value = [for u in var.users : "${u}@example.com"]
}

output "host_ips" {
  value = { for i, h in var.hosts : h => "10.0.1.${10 + i}" }
}

output "env_vars" {
  value = { for k, v in var.settings : "APP_${upper(k)}" => v }
}

output "public_ports" {
  value = [for name, s in var.services : s.port if s.public]
}

output "service_by_port" {
  value = { for name, s in var.services : s.port => name }
}

output "services_by_team" {
  value = { for name, s in var.services : s.team => name... }
}
