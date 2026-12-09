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
  value = <<-EOT
    Welcome to ${var.service} (${var.environment}).
    Managed by Terraform: do not edit by hand.
  EOT
}

output "env_file" {
  value = <<EOT
SERVICE=${var.service}
PORT=${var.port}
%{if var.debug~}
LOG_LEVEL=debug
%{endif~}
EOT
}

output "hosts_file" {
  value = <<EOT
%{for name, ip in var.hosts~}
${ip} ${name}
%{endfor~}
EOT
}

output "nginx_conf" {
  value = templatefile("${path.module}/templates/upstream.conf.tftpl", {
    service = var.service
    port    = var.port
    servers = var.upstreams
  })
}

output "container_definitions" {
  value = jsonencode([
    {
      name      = var.service
      image     = "registry.internal/${var.service}:${var.app_version}"
      essential = true
      portMappings = [
        { containerPort = var.port, protocol = "tcp" },
      ]
    },
  ])
}

output "user_data" {
  value = "#cloud-config\n${yamlencode({
    hostname       = var.service
    package_update = true
    packages       = var.packages
  })}"
}

output "enabled_features" {
  value = [for name, on in jsondecode(var.feature_flags_json) : name if on]
}
