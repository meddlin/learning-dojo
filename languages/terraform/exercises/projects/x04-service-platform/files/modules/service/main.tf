# One service on the shared platform. In real life this module would wrap a
# container service (for example aws_ecs_service with its task definition and a
# load balancer target group); here a terraform_data stands in for the deployment.
# You do not need to change this file.

variable "name" {
  description = "Service name, used in its endpoint."
  type        = string
}

variable "environment" {
  description = "dev or prod."
  type        = string
}

variable "platform_id" {
  description = "ID of the shared platform the service runs on."
  type        = string
}

variable "image" {
  description = "Container image, e.g. \"registry.example.com/api:1.4.2\"."
  type        = string
}

variable "replicas" {
  description = "How many copies to run."
  type        = number
}

variable "log_level" {
  description = "debug, info, warn or error."
  type        = string
}

variable "port" {
  description = "Port the container listens on."
  type        = number
}

variable "public" {
  description = "Whether the service is reachable from the internet."
  type        = bool
}

resource "terraform_data" "deployment" {
  input = {
    name        = var.name
    environment = var.environment
    platform_id = var.platform_id
    image       = var.image
    replicas    = var.replicas
    log_level   = var.log_level
    port        = var.port
    public      = var.public
  }
}

output "endpoint" {
  description = "Where to reach the service: a public HTTPS address, or an internal one with the port."
  value       = var.public ? "https://${var.name}.${var.environment}.example.com" : "http://${var.name}.${var.environment}.internal:${var.port}"
}

output "replicas" {
  description = "How many copies run."
  value       = terraform_data.deployment.output.replicas
}

output "platform_id" {
  description = "The platform the service runs on."
  value       = terraform_data.deployment.output.platform_id
}

output "deployment_id" {
  description = "ID of the deployment."
  value       = terraform_data.deployment.id
}
