output "id" {
  description = "Id of the deployment."
  value       = terraform_data.deployment.id
}

output "url" {
  description = "Where the service answers, such as \"http://api.dev.internal:8080\"."
  value       = "http://${var.name}.${var.environment}.internal:${terraform_data.deployment.output.port}"
}

output "replicas" {
  description = "How many copies of the service run."
  value       = terraform_data.deployment.output.replicas
}

output "image" {
  description = "The container image the service runs."
  value       = terraform_data.deployment.output.image
}
