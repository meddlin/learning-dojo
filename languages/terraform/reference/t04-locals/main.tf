variable "project" {
  description = "Short name of the project."
  type        = string
  default     = "shop"
}

variable "environment" {
  description = "Which environment this is: dev, staging or prod."
  type        = string
  default     = "dev"
}

variable "extra_tags" {
  description = "Tags the caller wants to add to everything."
  type        = map(string)
  default     = {}
}

locals {
  name_prefix = "${var.project}-${var.environment}"

  managed_tags = {
    project     = var.project
    environment = var.environment
    managed_by  = "terraform"
  }

  # Later arguments win, so a managed tag replaces an extra tag with the same key.
  common_tags = merge(var.extra_tags, local.managed_tags)

  is_production = var.environment == "prod"
}

output "name_prefix" {
  description = "Start of every name in this environment."
  value       = local.name_prefix
}

output "bucket_name" {
  description = "Name of the bucket for static assets."
  value       = "${local.name_prefix}-assets"
}

output "common_tags" {
  description = "Tags for every resource."
  value       = local.common_tags
}

output "is_production" {
  description = "Whether this is the production environment."
  value       = local.is_production
}
