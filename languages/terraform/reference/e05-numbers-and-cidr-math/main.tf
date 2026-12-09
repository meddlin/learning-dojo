variable "peak_rps" {
  description = "Requests per second at peak."
  type        = number
  default     = 1250
}

variable "rps_per_instance" {
  description = "Requests per second one instance can serve."
  type        = number
  default     = 400
}

variable "min_instances" {
  description = "Never run fewer instances than this."
  type        = number
  default     = 2
}

variable "zones" {
  description = "Availability zones, used in turn."
  type        = list(string)
  default     = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
}

variable "listener_ports" {
  description = "Ports the load balancer listens on."
  type        = list(number)
  default     = [443, 80, 8443]
}

variable "disk_sizes_gb" {
  description = "Sizes of one server's disks, in GB."
  type        = list(number)
  default     = [20, 50, 500]
}

variable "file_mode" {
  description = "A Unix file mode, written in octal."
  type        = string
  default     = "0644"
}

variable "vpc_cidr" {
  description = "The VPC's address range."
  type        = string
  default     = "10.20.0.0/16"
}

variable "subnet_number" {
  description = "Which subnet (8 bits longer than the VPC's prefix) the app gets."
  type        = number
  default     = 10
}

locals {
  instance_count = max(var.min_instances, ceil(var.peak_rps / var.rps_per_instance))
  app_subnet     = cidrsubnet(var.vpc_cidr, 8, var.subnet_number)
}

output "instance_count" {
  value = local.instance_count
}

output "max_unavailable" {
  value = floor(local.instance_count / 2)
}

output "instance_zones" {
  value = [for i in range(local.instance_count) : var.zones[i % length(var.zones)]]
}

output "port_range" {
  value = {
    from_port = min(var.listener_ports...)
    to_port   = max(var.listener_ports...)
  }
}

output "total_disk_gb" {
  value = sum(var.disk_sizes_gb)
}

output "file_mode_decimal" {
  value = parseint(var.file_mode, 8)
}

output "app_subnet" {
  value = local.app_subnet
}

output "gateway_ip" {
  value = cidrhost(local.app_subnet, 1)
}

output "netmask" {
  value = cidrnetmask(local.app_subnet)
}

output "tier_subnets" {
  value = cidrsubnets(var.vpc_cidr, 4, 4, 8)
}
