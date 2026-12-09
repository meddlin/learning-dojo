variable "name" {
  description = "Name of the service."
  type        = string
  default     = "shop"
}

variable "environment" {
  description = "dev, staging or prod."
  type        = string
  default     = "dev"
}

variable "zones" {
  description = "Availability zones the cluster spans."
  type        = list(string)
  default     = ["eu-west-1a"]
}

variable "replicas" {
  description = "How many replicas the cluster runs."
  type        = number
  default     = 1

  validation {
    condition     = var.replicas >= 0 && floor(var.replicas) == var.replicas
    error_message = "replicas must be a whole number, zero or more; got ${var.replicas}."
  }
}

resource "terraform_data" "cluster" {
  input = {
    name     = "${var.name}-${var.environment}"
    replicas = var.replicas
    zones    = var.zones
  }

  lifecycle {
    precondition {
      condition     = var.environment != "prod" || var.replicas >= 2
      error_message = "A production cluster needs at least 2 replicas; got ${var.replicas}."
    }

    precondition {
      condition     = var.environment != "prod" || length(var.zones) >= 2
      error_message = "A production cluster must span at least 2 zones; got ${jsonencode(var.zones)}."
    }
  }
}

resource "terraform_data" "load_balancer" {
  input = "${var.name}-${var.environment}-lb"

  lifecycle {
    postcondition {
      condition     = length(self.output) <= 32
      error_message = "Load balancer names are limited to 32 characters; \"${self.output}\" has ${length(self.output)}."
    }
  }
}

output "endpoint" {
  description = "Where clients reach the service."
  value       = "https://${terraform_data.load_balancer.output}.example.com"

  precondition {
    condition     = var.replicas > 0
    error_message = "With 0 replicas there is nothing behind the endpoint."
  }
}
