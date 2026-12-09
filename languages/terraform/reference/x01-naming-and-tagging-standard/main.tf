# A naming and tagging standard: no resources of its own, only names and tags
# for every other configuration to use.

variable "org" {
  description = "Organisation short name, e.g. \"Acme\"."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9]{2,10}$", var.org))
    error_message = "org must be 2 to 10 letters or digits, e.g. \"acme\"."
  }
}

variable "project" {
  description = "Project name as people write it, e.g. \"Payments Portal\"."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9 _-]{0,39}$", var.project))
    error_message = "project must start with a letter and have at most 40 letters, digits, spaces, hyphens or underscores."
  }
}

variable "environment" {
  description = "Which environment: dev, staging or prod."
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of dev, staging or prod."
  }
}

variable "component" {
  description = "The part of the project, e.g. \"API\"."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z][A-Za-z0-9 _-]{0,19}$", var.component))
    error_message = "component must start with a letter and have at most 20 letters, digits, spaces, hyphens or underscores."
  }
}

variable "extra_tags" {
  description = "Tags a team adds to the standard ones."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for key in keys(var.extra_tags) : !startswith(lower(key), "aws:")])
    error_message = "Tag keys starting with \"aws:\" (in any case) are reserved by AWS."
  }
}

variable "resource_kinds" {
  description = "The kinds of resource that need a name."
  type        = set(string)
  default     = ["bucket", "queue", "role"]
}

variable "max_prefix_length" {
  description = "Longest name prefix allowed."
  type        = number
  default     = 32

  validation {
    condition     = var.max_prefix_length >= 8 && var.max_prefix_length <= 63
    error_message = "max_prefix_length must be between 8 and 63."
  }
}

locals {
  # Lowercase, every run of other characters becomes one hyphen, none at the ends.
  normalised = {
    for part, value in {
      org       = var.org
      project   = var.project
      component = var.component
    } : part => trim(replace(lower(value), "/[^a-z0-9]+/", "-"), "-")
  }

  full_prefix = join("-", [local.normalised.org, var.environment, local.normalised.project, local.normalised.component])

  # Cut first, then tidy: the cut can land just after a hyphen.
  name_prefix = trimsuffix(substr(local.full_prefix, 0, var.max_prefix_length), "-")

  names = { for kind in var.resource_kinds : kind => "${local.name_prefix}-${kind}" }

  standard_tags = {
    Org         = local.normalised.org
    Project     = local.normalised.project
    Environment = var.environment
    Component   = local.normalised.component
    ManagedBy   = "terraform"
  }

  # merge() lets later maps win, so the standard tags go last and cannot be overridden.
  tags = merge(var.extra_tags, local.standard_tags)
}

output "name_prefix" {
  description = "<org>-<environment>-<project>-<component>, normalised and cut to max_prefix_length."
  value       = local.name_prefix
}

output "names" {
  description = "A name for each resource kind."
  value       = local.names
}

output "tags" {
  description = "The standard tags plus the extra ones."
  value       = local.tags
}

output "tags_by_kind" {
  description = "The tags for each resource kind, with its Name."
  value       = { for kind, name in local.names : kind => merge(local.tags, { Name = name }) }
}
