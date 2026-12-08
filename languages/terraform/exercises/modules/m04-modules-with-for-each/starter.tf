# Modules with for_each: one call of modules/service per entry in var.services,
# and an optional metrics service.

variable "environment" {
  description = "Environment to deploy, such as \"dev\" or \"prod\"."
  type        = string
  default     = "dev"
}

variable "services" {
  description = "The services to run, by name."
  type = map(object({
    image    = string
    replicas = optional(number, 1)
    port     = optional(number, 8080)
  }))
  default = {
    api = {
      image    = "acme/api:1.4.0"
      replicas = 2
    }
    web = {
      image = "acme/web:2.0.1"
    }
  }
}

variable "enable_metrics" {
  description = "Whether to run the metrics service too."
  type        = bool
  default     = false
}

# TODO: module "service"  one instance per entry in var.services
# TODO: module "metrics"  zero or one instance, depending on var.enable_metrics

output "service_ids" {
  description = "The id of each service in var.services, by name."
  value       = null # TODO
}

output "urls" {
  description = "Every service's URL by name, metrics included when it is on."
  value       = null # TODO
}

output "api_url" {
  description = "URL of the api service."
  value       = null # TODO
}

output "total_replicas" {
  description = "Replicas of all the services in var.services together."
  value       = null # TODO
}

output "metrics_url" {
  description = "URL of the metrics service, or null when it is off."
  value       = null # TODO
}
