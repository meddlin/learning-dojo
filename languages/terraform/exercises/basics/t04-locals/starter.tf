# Locals: values the configuration works out for itself.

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

# TODO: variable "extra_tags"  map(string), default {} (an empty map)

locals {
  name_prefix = null # TODO: "<project>-<environment>", for example "shop-dev"

  # TODO: common_tags    the tags in var.extra_tags plus the managed tags
  #                      (project, environment, managed_by = "terraform"); the managed tags win
  # TODO: is_production  true only when environment is "prod"
}

output "name_prefix" {
  description = "Start of every name in this environment."
  value       = local.name_prefix
}

# TODO: output "bucket_name"    "<name_prefix>-assets"
# TODO: output "common_tags"    local.common_tags
# TODO: output "is_production"  local.is_production
