# String functions: turn free text into names that follow the rules.

variable "project_name" {
  description = "The project's name, as people type it."
  type        = string
  default     = "Customer Portal (Beta)"

  # TODO: a validation block that rejects an empty or blank name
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

# Tip: work the slug out once in a locals block and reuse it below.

output "slug" {
  value = null # TODO: "customer-portal-beta"
}

output "env_prefix" {
  value = null # TODO: "CUSTOMER_PORTAL_BETA"
}

output "instance_name" {
  value = null # TODO: "customer-portal-beta-prod-03"
}

output "storage_account_name" {
  value = null # TODO: "stcustomerportalbeta" (at most 24 characters)
}

output "image_tag" {
  value = null # TODO: "1.4.2"
}

output "trusted_image" {
  value = null # TODO: true for registry.internal/ images not tagged :latest
}

output "resolv_conf" {
  value = null # TODO: "nameserver 10.0.0.2\nnameserver 10.0.0.3"
}
