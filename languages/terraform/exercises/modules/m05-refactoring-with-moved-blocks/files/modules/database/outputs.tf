output "id" {
  description = "Id of the database."
  value       = terraform_data.this.id
}

output "name" {
  description = "Name of the database."
  value       = terraform_data.this.output.name
}
