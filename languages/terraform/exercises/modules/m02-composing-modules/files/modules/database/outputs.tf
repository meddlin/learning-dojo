output "id" {
  description = "Id of the database instance."
  value       = terraform_data.instance.id
}

output "endpoint" {
  description = "host:port to connect to, such as \"shop-db.1f0c79ad.db.internal:5432\"."
  value       = local.endpoint
}

output "subnet_ids" {
  description = "Subnets the database was placed in."
  value       = terraform_data.instance.output.subnet_ids
}
