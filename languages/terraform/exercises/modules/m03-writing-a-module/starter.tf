# Writing a module. This folder is a reusable module: examples/basic/main.tf
# calls it with source = "../..", and so could any other configuration.
# Give it a careful interface: typed inputs, validation, useful outputs.

variable "name" {
  description = "Name of the server group, such as \"web\"."
  type        = string
  # TODO: validation: only lowercase letters, digits and hyphens, starting with a letter
}

variable "environment" {
  description = "Environment the servers belong to: dev, staging or prod."
  type        = string
  # TODO: validation: one of dev, staging, prod
}

variable "server" {
  description = "Sizing of the group. Every attribute is optional."
  type        = any # TODO: an object type: size (default "small"), instances (default 1), public (default false)
  default     = {}
  # TODO: validation: size is small, medium or large
}

variable "tags" {
  description = "Extra tags for every server."
  type        = map(string)
  default     = {}
}

# TODO: locals: the instance type for the size, the "<name>-<environment>" prefix, the tags
# TODO: resource "terraform_data" "server", one per instance

output "names" {
  description = "Names of the servers, in order, such as [\"web-dev-1\"]."
  value       = null # TODO
}

output "instance_type" {
  description = "Instance type every server uses."
  value       = null # TODO
}

output "tags" {
  description = "Tags on every server."
  value       = null # TODO
}

output "servers" {
  description = "Every server by name: its id, instance type and whether it is public."
  value       = null # TODO
}
