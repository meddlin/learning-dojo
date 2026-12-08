variable "environment" {
  description = "dev, staging or prod. Leave it unset to follow the workspace."
  type        = string
  default     = null

  validation {
    condition     = var.environment == null ? true : contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be \"dev\", \"staging\" or \"prod\"."
  }
}

locals {
  settings_by_environment = {
    dev = {
      instance_count = 1
      instance_type  = "t3.small"
      backups        = false
    }
    staging = {
      instance_count = 2
      instance_type  = "t3.medium"
      backups        = true
    }
    prod = {
      instance_count = 3
      instance_type  = "m6i.large"
      backups        = true
    }
  }

  # The variable wins; otherwise the workspace names the environment, and "default" means dev.
  environment = coalesce(var.environment, terraform.workspace == "default" ? "dev" : terraform.workspace)
  settings    = local.settings_by_environment[local.environment]
}

resource "terraform_data" "server" {
  count = local.settings.instance_count

  input = {
    name          = "shop-${local.environment}-${count.index + 1}"
    instance_type = local.settings.instance_type
  }
}

output "environment" {
  description = "The environment this run deploys."
  value       = local.environment
}

output "settings" {
  description = "The chosen environment's settings."
  value       = local.settings
}

output "server_names" {
  description = "The servers' names, in order."
  value       = terraform_data.server[*].output.name
}
