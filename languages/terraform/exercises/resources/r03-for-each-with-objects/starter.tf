# for_each over a map of objects, filtered, then chained into a second resource.

variable "services" {
  description = "Service name => settings."
  type = map(object({
    port    = number
    enabled = optional(bool, true)
  }))
  default = {
    web    = { port = 80 }
    api    = { port = 8080 }
    legacy = { port = 8000, enabled = false }
  }
}

# TODO: resource "terraform_data" "service"
#       one instance per *enabled* service, input "<name>.internal:<port>"

# TODO: resource "terraform_data" "health_check"
#       one instance per instance of terraform_data.service,
#       input = { service_id = <the service's id>, url = "http://<the service's output>/healthz" }

output "endpoints" {
  description = "Service name => address."
  value       = null # TODO
}

output "service_ids" {
  description = "Service name => id."
  value       = null # TODO
}

output "health_checks" {
  description = "Service name => health check."
  value       = null # TODO
}
