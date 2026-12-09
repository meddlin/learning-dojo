# Custom conditions: assumptions (preconditions) and guarantees (postconditions).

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

  # TODO: validation: a whole number, zero or more
}

resource "terraform_data" "cluster" {
  input = {
    name     = "${var.name}-${var.environment}"
    replicas = var.replicas
    zones    = var.zones
  }

  # TODO: lifecycle with two preconditions:
  #       in "prod", at least 2 replicas; in "prod", at least 2 zones
}

resource "terraform_data" "load_balancer" {
  input = "${var.name}-${var.environment}-lb"

  # TODO: lifecycle with a postcondition: the name (self.output) is at most 32 characters
}

output "endpoint" {
  description = "Where clients reach the service."
  value       = "https://${terraform_data.load_balancer.output}.example.com"

  # TODO: precondition: replicas is greater than 0
}
