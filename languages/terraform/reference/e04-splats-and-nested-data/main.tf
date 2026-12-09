variable "servers" {
  description = "The server inventory."
  type = list(object({
    name  = string
    role  = string
    ip    = string
    disks = list(object({ device = string, size_gb = number }))
    tags  = map(string)
  }))
  default = [
    {
      name  = "web-1"
      role  = "web"
      ip    = "10.0.1.11"
      disks = [{ device = "/dev/sda", size_gb = 20 }]
      tags  = { team = "frontend", env = "prod" }
    },
    {
      name  = "web-2"
      role  = "web"
      ip    = "10.0.1.12"
      disks = [{ device = "/dev/sda", size_gb = 20 }]
      tags  = { team = "frontend", env = "prod" }
    },
    {
      name = "db-1"
      role = "database"
      ip   = "10.0.2.10"
      disks = [
        { device = "/dev/sda", size_gb = 50 },
        { device = "/dev/sdb", size_gb = 500 },
      ]
      tags = { team = "payments", env = "prod", backup = "daily" }
    },
    {
      name  = "bastion"
      role  = "bastion"
      ip    = "10.0.0.5"
      disks = [{ device = "/dev/sda", size_gb = 10 }]
      tags  = { team = "platform", env = "prod" }
    },
  ]
}

locals {
  servers_by_name = { for s in var.servers : s.name => s }
}

output "server_names" {
  value = var.servers[*].name
}

output "boot_disk_sizes" {
  value = var.servers[*].disks[0].size_gb
}

output "bastion_ip" {
  value = one([for s in var.servers : s.ip if s.role == "bastion"])
}

output "servers_by_name" {
  value = local.servers_by_name
}

output "ips_in_name_order" {
  value = values(local.servers_by_name)[*].ip
}

output "disk_ids" {
  value = flatten([
    for s in var.servers : [
      for d in s.disks : "${s.name}:${d.device}"
    ]
  ])
}
