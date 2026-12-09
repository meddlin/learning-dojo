# Naming and tagging standard: names and tags for every other configuration to use.
# The four required inputs get their values from terraform.tfvars.

variable "org" {
  description = "Organisation short name, e.g. \"Acme\"."
  type        = string

  # TODO: validation: 2 to 10 letters or digits
}

variable "project" {
  description = "Project name as people write it, e.g. \"Payments Portal\"."
  type        = string

  # TODO: validation: starts with a letter; letters, digits, spaces, - and _; at most 40 characters
}

variable "environment" {
  description = "Which environment: dev, staging or prod."
  type        = string

  # TODO: validation: exactly "dev", "staging" or "prod"
}

variable "component" {
  description = "The part of the project, e.g. \"API\"."
  type        = string

  # TODO: validation: like project, at most 20 characters
}

# TODO: variable "extra_tags"         map(string), default {}; no key may start with "aws:" in any case
# TODO: variable "resource_kinds"     set(string), default ["bucket", "queue", "role"]
# TODO: variable "max_prefix_length"  number, default 32

locals {
  # TODO: the normalised org, project and component
  # TODO: the full prefix, then the prefix cut to max_prefix_length without a trailing hyphen
  # TODO: the standard tags, and the merged tags (standard tags win)
}

output "name_prefix" {
  description = "<org>-<environment>-<project>-<component>, normalised and cut to max_prefix_length."
  value       = null # TODO
}

output "names" {
  description = "A name for each resource kind."
  value       = null # TODO: { <kind> = "<name_prefix>-<kind>" }
}

output "tags" {
  description = "The standard tags plus the extra ones."
  value       = null # TODO
}

output "tags_by_kind" {
  description = "The tags for each resource kind, with its Name."
  value       = null # TODO
}
