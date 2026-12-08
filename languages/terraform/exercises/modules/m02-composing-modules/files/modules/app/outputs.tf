output "id" {
  description = "Id of the application service."
  value       = terraform_data.service.id
}

output "url" {
  description = "Where the application answers, such as \"https://shop.internal\"."
  value       = "https://${terraform_data.service.output.name}.internal"
}

output "settings" {
  description = "What the service was deployed with: network_id, subnet_ids, database_endpoint and replicas."
  value = {
    network_id        = terraform_data.service.output.network_id
    subnet_ids        = terraform_data.service.output.subnet_ids
    database_endpoint = terraform_data.service.output.database_endpoint
    replicas          = terraform_data.service.output.replicas
  }
}
