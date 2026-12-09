# Reading data files: the data lives in data/, the logic lives here.

variable "environment" {
  description = "Deployment environment. Picks the login banner."
  type        = string
  default     = "dev"
}

# Tip: decode each file once in a locals block, for example
#   servers = jsondecode(file("${path.module}/data/servers.json")).servers

output "server_sizes" {
  value = null # TODO: { "batch-1" = "c6i.xlarge", ... } from data/servers.json
}

output "admins" {
  value = null # TODO: ["ada", "linus"] from data/users.csv
}

output "vpc_cidr" {
  value = null # TODO: "10.30.0.0/16" from data/network.yaml
}

output "public_subnet_cidrs" {
  value = null # TODO: ["10.30.0.0/24", "10.30.1.0/24"]
}

output "ssh_keys" {
  value = null # TODO: { ada = "ssh-ed25519 ...", ... } from data/ssh_keys/*.pub
}

output "login_banner" {
  value = null # TODO: data/banners/<environment>.txt, or "Authorised use only."
}
