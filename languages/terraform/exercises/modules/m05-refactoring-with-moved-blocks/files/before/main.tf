# The configuration as it was before the refactor. Its resources are what the
# state still records. The tests apply this folder first, then your main.tf on
# the same state; the outputs keep the ids everything had, to compare with.

variable "servers" {
  description = "Servers to run, in order."
  type        = list(string)
  default     = ["api", "web"]
}

resource "terraform_data" "bucket" {
  input = {
    name = "acme-logs"
  }
}

resource "terraform_data" "server" {
  count = length(var.servers)

  input = {
    name = var.servers[count.index]
    size = "small"
  }
}

resource "terraform_data" "database" {
  input = {
    name   = "orders"
    engine = "postgres"
  }
}

output "bucket_id" {
  description = "Id of terraform_data.bucket."
  value       = terraform_data.bucket.id
}

output "server_ids" {
  description = "Ids of terraform_data.server[0] (api) and terraform_data.server[1] (web)."
  value       = terraform_data.server[*].id
}

output "database_id" {
  description = "Id of terraform_data.database."
  value       = terraform_data.database.id
}
