# One configuration, several environments.

variable "environment" {
  description = "dev, staging or prod. Leave it unset to follow the workspace."
  type        = string
  default     = null

  # TODO: a validation: either null or one of "dev", "staging", "prod"
}

locals {
  # TODO: the settings of each environment, keyed by name (see the table in the task)

  # TODO: the environment: var.environment if it is set; otherwise the workspace's name,
  #       except that the "default" workspace means "dev"

  # TODO: the chosen environment's settings
}

# TODO: resource "terraform_data" "server"
#       one per instance, input = { name = "shop-<environment>-<n>" (n from 1), instance_type = ... }

output "environment" {
  description = "The environment this run deploys."
  value       = null # TODO
}

# TODO: output "settings"      the chosen environment's settings
# TODO: output "server_names"  the servers' names, in order
