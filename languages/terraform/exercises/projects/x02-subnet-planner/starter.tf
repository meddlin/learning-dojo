# Subnet planner: four tier blocks per VPC, one subnet per tier and availability zone.

variable "vpc_cidr" {
  description = "The VPC's address range."
  type        = string
  default     = "10.0.0.0/16"

  # TODO: validation: an IPv4 CIDR block
}

variable "azs" {
  description = "Availability zones, in a fixed order: only ever add new ones at the end."
  type        = list(string)
  default     = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]

  # TODO: validation: at least one, none repeated
}

variable "tiers" {
  description = "Subnet tiers and the prefix length of their subnets, in a fixed order: only ever add new ones at the end."
  type = list(object({
    name          = string
    prefix_length = number
  }))
  default = [
    { name = "public", prefix_length = 24 },
    { name = "private", prefix_length = 20 },
    { name = "data", prefix_length = 24 },
  ]

  # TODO: validation: at most 4 tiers, names not repeated
  # TODO: validation: the plan fits (see the task)
}

locals {
  # TODO: the VPC's prefix length
  # TODO: tier_blocks: tier name => block i of four
  # TODO: subnets: "<tier>-<az>" => { cidr, az, tier }
}

# TODO: resource "terraform_data" "subnet", one per subnet

output "tier_blocks" {
  description = "The block of the VPC each tier's subnets come from."
  value       = null # TODO
}

output "subnets" {
  description = "Every subnet, keyed \"<tier>-<az>\"."
  value       = null # TODO
}

output "cidrs_by_tier" {
  description = "Each tier's CIDR blocks, in availability zone order."
  value       = null # TODO
}
