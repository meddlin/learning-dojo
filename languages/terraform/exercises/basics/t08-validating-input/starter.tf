# Validating input: add validation blocks (and nullable) to these variables.

variable "name" {
  description = "Name of the service."
  type        = string
  default     = "web"

  # TODO: 3 to 20 characters
  # TODO: only lowercase letters, digits and hyphens, starting with a letter
}

variable "environment" {
  description = "Which environment this is."
  type        = string
  default     = "dev"

  # TODO: one of "dev", "staging", "prod"
}

variable "cidr_block" {
  description = "Address range of the service's network."
  type        = string
  default     = "10.0.0.0/16"

  # TODO: a valid CIDR block
}

variable "instance_count" {
  description = "How many instances to run."
  type        = number
  default     = 1

  # TODO: a whole number from 1 to 10
}

variable "owner" {
  description = "Team that owns the service."
  type        = string
  default     = "platform"

  # TODO: never null; null means the default
}

output "service" {
  value = {
    name           = var.name
    environment    = var.environment
    cidr_block     = var.cidr_block
    instance_count = var.instance_count
    owner          = var.owner
  }
}
