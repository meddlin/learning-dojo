# Plans the subnets of a VPC: every tier gets a quarter of the VPC, and every
# availability zone gets one subnet of the tier's size inside that quarter.

variable "vpc_cidr" {
  description = "The VPC's address range."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr must be an IPv4 CIDR block such as \"10.0.0.0/16\"."
  }
}

variable "azs" {
  description = "Availability zones, in a fixed order: only ever add new ones at the end."
  type        = list(string)
  default     = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]

  validation {
    condition     = length(var.azs) > 0 && length(distinct(var.azs)) == length(var.azs)
    error_message = "azs must list at least one availability zone, each once."
  }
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

  validation {
    condition     = length(var.tiers) <= 4 && length(distinct(var.tiers[*].name)) == length(var.tiers)
    error_message = "There is room for at most 4 tiers, each with its own name."
  }

  # Checks the whole plan before any address is worked out.
  validation {
    condition = alltrue([
      for t in var.tiers :
      t.prefix_length >= tonumber(split("/", var.vpc_cidr)[1]) + 2 &&
      t.prefix_length <= 28 &&
      length(var.azs) <= pow(2, t.prefix_length - tonumber(split("/", var.vpc_cidr)[1]) - 2)
    ])
    error_message = "The plan does not fit: each tier's block is a quarter of the VPC, its subnets can be no bigger than the block and no smaller than /28, and the block must hold one subnet per availability zone."
  }
}

locals {
  vpc_prefix = tonumber(split("/", var.vpc_cidr)[1])

  # Tier i gets block i of four; a fourth tier slot stays free for later.
  tier_blocks = { for i, t in var.tiers : t.name => cidrsubnet(var.vpc_cidr, 2, i) }

  # AZ j gets subnet j inside its tier's block.
  subnets = merge([
    for t in var.tiers : {
      for j, az in var.azs : "${t.name}-${az}" => {
        cidr = cidrsubnet(local.tier_blocks[t.name], t.prefix_length - local.vpc_prefix - 2, j)
        az   = az
        tier = t.name
      }
    }
  ]...)
}

# Stands in for aws_subnet: one per planned subnet, addressed by "<tier>-<az>".
resource "terraform_data" "subnet" {
  for_each = local.subnets

  input = each.value
}

output "tier_blocks" {
  description = "The block of the VPC each tier's subnets come from."
  value       = local.tier_blocks
}

output "subnets" {
  description = "Every subnet, keyed \"<tier>-<az>\"."
  value       = local.subnets
}

output "cidrs_by_tier" {
  description = "Each tier's CIDR blocks, in availability zone order."
  value = {
    for t in var.tiers : t.name => [for az in var.azs : local.subnets["${t.name}-${az}"].cidr]
  }
}
