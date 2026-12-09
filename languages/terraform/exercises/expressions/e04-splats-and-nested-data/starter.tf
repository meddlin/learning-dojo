# Splats and nested data: reach into a list of servers.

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

output "server_names" {
  value = null # TODO: ["web-1", "web-2", "db-1", "bastion"]
}

output "boot_disk_sizes" {
  value = null # TODO: [20, 20, 50, 10]
}

output "bastion_ip" {
  value = "TODO" # TODO: the bastion's IP, or null when there is no bastion
}

output "servers_by_name" {
  value = null # TODO: { "web-1" = { name = "web-1", ... }, ... }
}

output "ips_in_name_order" {
  value = null # TODO: IPs sorted by server name
}

output "disk_ids" {
  value = null # TODO: ["web-1:/dev/sda", ...]
}
