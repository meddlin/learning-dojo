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

module "service" {
  source   = "./modules/service"
  for_each = var.services

  name        = each.key
  environment = var.environment
  image       = each.value.image
  replicas    = each.value.replicas
  port        = each.value.port
}

module "metrics" {
  source = "./modules/service"
  count  = var.enable_metrics ? 1 : 0

  name        = "metrics"
  environment = var.environment
  image       = "prom/prometheus:v2.53.0"
  port        = 9090
}

output "service_ids" {
  description = "The id of each service in var.services, by name."
  value       = { for name, svc in module.service : name => svc.id }
}

output "urls" {
  description = "Every service's URL by name, metrics included when it is on."
  value = merge(
    { for name, svc in module.service : name => svc.url },
    { for m in module.metrics : "metrics" => m.url },
  )
}

output "api_url" {
  description = "URL of the api service."
  value       = module.service["api"].url
}

output "total_replicas" {
  description = "Replicas of all the services in var.services together."
  value       = sum([for svc in values(module.service) : svc.replicas])
}

output "metrics_url" {
  description = "URL of the metrics service, or null when it is off."
  value       = one(module.metrics[*].url)
}
