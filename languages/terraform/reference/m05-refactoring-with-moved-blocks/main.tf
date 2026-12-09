# The refactored layout. The moved blocks tell Terraform that the objects in
# the state under their old addresses are the ones these blocks now describe.

variable "servers" {
  description = "Servers to run, by name."
  type        = set(string)
  default     = ["api", "web"]
}

resource "terraform_data" "log_bucket" {
  input = {
    name = "acme-logs"
  }
}

moved {
  from = terraform_data.bucket
  to   = terraform_data.log_bucket
}

resource "terraform_data" "server" {
  for_each = var.servers

  input = {
    name = each.key
    size = "small"
  }
}

moved {
  from = terraform_data.server[0]
  to   = terraform_data.server["api"]
}

moved {
  from = terraform_data.server[1]
  to   = terraform_data.server["web"]
}

module "database" {
  source = "./modules/database"

  name = "orders"
}

moved {
  from = terraform_data.database
  to   = module.database.terraform_data.this
}

output "log_bucket_id" {
  description = "Id of the logs bucket."
  value       = terraform_data.log_bucket.id
}

output "server_ids" {
  description = "Id of each server, by name."
  value       = { for name, server in terraform_data.server : name => server.id }
}

output "database_id" {
  description = "Id of the database."
  value       = module.database.id
}
