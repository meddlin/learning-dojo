# A reusable module: a group of identical servers (think aws_instance with count).
# Callers decide the name, the environment and the sizing; nothing here is
# specific to one environment.

terraform {
  required_version = ">= 1.3" # optional() with defaults
}

variable "name" {
  description = "Name of the server group, such as \"web\": lowercase letters, digits and hyphens, starting with a letter."
  type        = string

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.name))
    error_message = "name may only contain lowercase letters, digits and hyphens, and must start with a letter."
  }
}

variable "environment" {
  description = "Environment the servers belong to: dev, staging or prod."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of dev, staging or prod."
  }
}

variable "server" {
  description = "Sizing of the group. Every attribute is optional."
  type = object({
    size      = optional(string, "small")
    instances = optional(number, 1)
    public    = optional(bool, false)
  })
  default = {}

  validation {
    condition     = contains(["small", "medium", "large"], var.server.size)
    error_message = "server.size must be small, medium or large."
  }
}

variable "tags" {
  description = "Extra tags for every server."
  type        = map(string)
  default     = {}
}

locals {
  instance_types = {
    small  = "t3.small"
    medium = "t3.medium"
    large  = "t3.large"
  }

  instance_type = local.instance_types[var.server.size]
  prefix        = "${var.name}-${var.environment}"

  tags = merge(var.tags, {
    name        = var.name
    environment = var.environment
    managed_by  = "terraform"
  })
}

resource "terraform_data" "server" {
  count = var.server.instances

  input = {
    name          = "${local.prefix}-${count.index + 1}"
    instance_type = local.instance_type
    public        = var.server.public
    tags          = local.tags
  }
}

output "names" {
  description = "Names of the servers, in order, such as [\"web-dev-1\"]."
  value       = terraform_data.server[*].output.name
}

output "instance_type" {
  description = "Instance type every server uses."
  value       = local.instance_type
}

output "tags" {
  description = "Tags on every server."
  value       = local.tags
}

output "servers" {
  description = "Every server by name: its id, instance type and whether it is public."
  value = {
    for s in terraform_data.server : s.output.name => {
      id            = s.id
      instance_type = s.output.instance_type
      public        = s.output.public
    }
  }
}
