variable "environment" {
  description = "Deployment environment. Picks the login banner."
  type        = string
  default     = "dev"
}

locals {
  servers     = jsondecode(file("${path.module}/data/servers.json")).servers
  users       = csvdecode(file("${path.module}/data/users.csv"))
  network     = yamldecode(file("${path.module}/data/network.yaml"))
  keys_dir    = "${path.module}/data/ssh_keys"
  banner_file = "${path.module}/data/banners/${var.environment}.txt"
}

output "server_sizes" {
  value = { for s in local.servers : s.name => s.size }
}

output "admins" {
  value = [for u in local.users : u.username if u.admin == "true"]
}

output "vpc_cidr" {
  value = local.network.vpc_cidr
}

output "public_subnet_cidrs" {
  value = [for s in local.network.subnets : s.cidr if s.public]
}

output "ssh_keys" {
  value = {
    for f in fileset(local.keys_dir, "*.pub") :
    trimsuffix(f, ".pub") => trimspace(file("${local.keys_dir}/${f}"))
  }
}

output "login_banner" {
  value = fileexists(local.banner_file) ? trimspace(file(local.banner_file)) : "Authorised use only."
}
