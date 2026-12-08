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

resource "terraform_data" "server" {
  for_each = toset(var.server_names)

  input            = "${each.key}.internal"
  triggers_replace = each.key
}

resource "terraform_data" "record" {
  for_each = var.dns_records

  input = "${each.key}.example.com A ${each.value}"
}

output "server_ids" {
  description = "Server name => id."
  value       = { for name, s in terraform_data.server : name => s.id }
}

output "hostnames" {
  description = "Every server's hostname, in name order."
  value       = [for s in terraform_data.server : s.output]
}

output "records" {
  description = "Record name => record text."
  value       = { for name, r in terraform_data.record : name => r.output }
}
