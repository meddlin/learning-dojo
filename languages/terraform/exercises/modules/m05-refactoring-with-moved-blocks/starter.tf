# A colleague refactored this configuration (the old version is in before/main.tf):
#   - terraform_data.bucket is now terraform_data.log_bucket,
#   - the servers use for_each over their names instead of count,
#   - the database lives in modules/database, where it is terraform_data.this.
# As it stands, a plan against the old state destroys and recreates all four
# objects. Add moved blocks so that every one of them keeps its identity.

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

# TODO: moved block for the bucket's new name

resource "terraform_data" "server" {
  for_each = var.servers

  input = {
    name = each.key
    size = "small"
  }
}

# TODO: moved blocks for the servers (in before/, api was index 0 and web index 1)

module "database" {
  source = "./modules/database"

  name = "orders"
}

# TODO: moved block for the database's move into the module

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
