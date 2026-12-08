variable "project_name" {
  description = "The project's name, as people type it."
  type        = string
  default     = "Customer Portal (Beta)"

  validation {
    condition     = length(trimspace(var.project_name)) > 0
    error_message = "project_name must not be empty or blank."
  }
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "prod"
}

variable "instance_number" {
  description = "Which instance this is (1, 2, 3, ...)."
  type        = number
  default     = 3
}

variable "image" {
  description = "Container image reference: <registry>/<path>:<tag>."
  type        = string
  default     = "registry.internal/payments/api:1.4.2"
}

variable "dns_servers" {
  description = "Comma-separated DNS server addresses, spaces allowed."
  type        = string
  default     = "10.0.0.2, 10.0.0.3"
}

locals {
  slug        = trim(replace(lower(var.project_name), "/[^a-z0-9]+/", "-"), "-")
  nameservers = split(",", replace(var.dns_servers, " ", ""))
}

output "slug" {
  value = local.slug
}

output "env_prefix" {
  value = upper(replace(local.slug, "-", "_"))
}

output "instance_name" {
  value = format("%s-%s-%02d", local.slug, var.environment, var.instance_number)
}

output "storage_account_name" {
  value = substr("st${replace(local.slug, "-", "")}", 0, 24)
}

output "image_tag" {
  value = split(":", var.image)[1]
}

output "trusted_image" {
  value = startswith(var.image, "registry.internal/") && !endswith(var.image, ":latest")
}

output "resolv_conf" {
  value = join("\n", formatlist("nameserver %s", local.nameservers))
}
