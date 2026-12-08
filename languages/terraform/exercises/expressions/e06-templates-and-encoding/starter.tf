# Templates and encoding: produce exact text for other programs.

variable "service" {
  description = "Name of the service."
  type        = string
  default     = "checkout"
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "prod"
}

variable "port" {
  description = "Port the service listens on."
  type        = number
  default     = 8080
}

variable "app_version" {
  description = "Version of the service's container image."
  type        = string
  default     = "1.4.2"
}

variable "debug" {
  description = "Turn on debug logging."
  type        = bool
  default     = false
}

variable "hosts" {
  description = "Host names and their addresses, for /etc/hosts."
  type        = map(string)
  default = {
    "web-1" = "10.0.1.11"
    "web-2" = "10.0.1.12"
    "db-1"  = "10.0.2.10"
  }
}

variable "upstreams" {
  description = "Addresses of the servers behind the load balancer."
  type        = list(string)
  default     = ["10.0.1.11", "10.0.1.12"]
}

variable "packages" {
  description = "Packages to install when the machine first boots."
  type        = list(string)
  default     = ["nginx", "jq"]
}

variable "feature_flags_json" {
  description = "Feature flags as JSON, as a configuration service hands them out."
  type        = string
  default     = "{\"new_checkout\": true, \"dark_mode\": false, \"beta_banner\": true}"
}

output "motd" {
  value = null # TODO: a heredoc: "Welcome to checkout (prod).\nManaged by ..."
}

output "env_file" {
  value = null # TODO: a heredoc with %{ if }: "SERVICE=checkout\nPORT=8080\n"
}

output "hosts_file" {
  value = null # TODO: a heredoc with %{ for }: "10.0.2.10 db-1\n..."
}

output "nginx_conf" {
  value = null # TODO: templatefile("${path.module}/templates/upstream.conf.tftpl", { ... })
}

output "container_definitions" {
  value = null # TODO: jsonencode([{ ... }])
}

output "user_data" {
  value = null # TODO: "#cloud-config\n" followed by yamlencode({ ... })
}

output "enabled_features" {
  value = null # TODO: ["beta_banner", "new_checkout"]
}
