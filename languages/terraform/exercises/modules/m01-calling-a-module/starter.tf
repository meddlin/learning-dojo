# Calling a module. The bucket module lives in modules/bucket/: read its
# variables.tf (inputs) and outputs.tf (outputs) first, then call it twice.

variable "environment" {
  description = "Environment to deploy, such as \"dev\" or \"prod\"."
  type        = string
  default     = "dev"
}

# TODO: module "logs"    source "./modules/bucket", name "logs", environment from var.environment
# TODO: module "assets"  name "assets", the same environment, versioning off, tag team = "web"

output "logs_bucket" {
  description = "Full name of the logs bucket."
  value       = null # TODO: read it from the logs module
}

output "assets_arn" {
  description = "ARN of the assets bucket."
  value       = null # TODO
}

output "assets_tags" {
  description = "Every tag on the assets bucket."
  value       = null # TODO
}

output "versioning" {
  description = "Whether each bucket keeps old versions."
  value       = null # TODO: { logs = ..., assets = ... }
}

output "bucket_ids" {
  description = "The id of each bucket."
  value       = null # TODO: { logs = ..., assets = ... }
}
