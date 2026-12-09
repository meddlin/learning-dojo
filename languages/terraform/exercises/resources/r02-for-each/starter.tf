# for_each: one instance per key, addressed by that key.

variable "server_names" {
  description = "One server per name."
  type        = list(string)
  default     = ["web", "api", "worker"]
}

variable "dns_records" {
  description = "Record name => IP address."
  type        = map(string)
  default = {
    www = "10.0.0.10"
    api = "10.0.0.20"
  }
}

# TODO: resource "terraform_data" "server"
#       one instance per name (for_each), input "<name>.internal", triggers_replace = the name

# TODO: resource "terraform_data" "record"
#       one instance per entry of var.dns_records (for_each), input "<name>.example.com A <ip>"

output "server_ids" {
  description = "Server name => id."
  value       = null # TODO
}

output "hostnames" {
  description = "Every server's hostname, in name order."
  value       = null # TODO
}

output "records" {
  description = "Record name => record text."
  value       = null # TODO
}
