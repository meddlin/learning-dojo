# Numbers and CIDR math: size a fleet, then carve up a network.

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

output "instance_count" {
  value = null # TODO: 4 with the defaults
}

output "max_unavailable" {
  value = null # TODO: half of instance_count, rounded down
}

output "instance_zones" {
  value = null # TODO: ["eu-west-1a", "eu-west-1b", "eu-west-1c", "eu-west-1a"]
}

output "port_range" {
  value = null # TODO: { from_port = 80, to_port = 8443 }
}

output "total_disk_gb" {
  value = null # TODO: 570
}

output "file_mode_decimal" {
  value = null # TODO: 420
}

output "app_subnet" {
  value = null # TODO: "10.20.10.0/24"
}

output "gateway_ip" {
  value = null # TODO: "10.20.10.1"
}

output "netmask" {
  value = null # TODO: "255.255.255.0"
}

output "tier_subnets" {
  value = null # TODO: ["10.20.0.0/20", "10.20.16.0/20", "10.20.32.0/24"]
}
