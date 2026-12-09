variable "name" {
  description = "Name of the service."
  type        = string
  default     = "web"

  validation {
    condition     = length(var.name) >= 3 && length(var.name) <= 20
    error_message = "name must be 3 to 20 characters long."
  }

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.name))
    error_message = "name may contain only lowercase letters, digits and hyphens, and must start with a letter."
  }
}

variable "environment" {
  description = "Which environment this is."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be \"dev\", \"staging\" or \"prod\"."
  }
}

variable "cidr_block" {
  description = "Address range of the service's network."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "cidr_block must be a valid CIDR block, such as \"10.0.0.0/16\"."
  }
}

variable "instance_count" {
  description = "How many instances to run."
  type        = number
  default     = 1

  validation {
    condition     = floor(var.instance_count) == var.instance_count
    error_message = "instance_count must be a whole number."
  }

  validation {
    condition     = var.instance_count >= 1 && var.instance_count <= 10
    error_message = "instance_count must be from 1 to 10."
  }
}

variable "owner" {
  description = "Team that owns the service."
  type        = string
  default     = "platform"
  nullable    = false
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
