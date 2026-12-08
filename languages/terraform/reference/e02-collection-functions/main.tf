variable "office_cidrs" {
  description = "Address ranges of the offices."
  type        = list(string)
  default     = ["203.0.113.0/24", "198.51.100.0/24"]
}

variable "vpn_cidrs" {
  description = "Address ranges handed out by the VPN."
  type        = list(string)
  default     = ["10.8.0.0/16", "203.0.113.0/24"]
}

variable "default_tags" {
  description = "Tags every resource gets."
  type        = map(string)
  default = {
    managed_by = "terraform"
    team       = "platform"
  }
}

variable "tags" {
  description = "Tags for this project. They win over default_tags."
  type        = map(string)
  default = {
    team        = "payments"
    cost_centre = "cc-1042"
  }
}

variable "environment" {
  description = "Deployment environment: dev, staging or prod."
  type        = string
  default     = "staging"

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be dev, staging or prod."
  }
}

variable "instance_types" {
  description = "Instance type per environment. Environments not listed get t3.micro."
  type        = map(string)
  default = {
    prod    = "m6i.large"
    staging = "t3.medium"
  }
}

variable "subnet_names" {
  description = "Subnet names, in the same order as subnet_cidrs."
  type        = list(string)
  default     = ["public", "private", "data"]
}

variable "subnet_cidrs" {
  description = "Subnet ranges, in the same order as subnet_names."
  type        = list(string)
  default     = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
}

variable "zones" {
  description = "Availability zones to spread instances across."
  type        = list(string)
  default     = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
}

variable "instance_index" {
  description = "Which instance to place (0, 1, 2, ...)."
  type        = number
  default     = 1
}

variable "on_call" {
  description = "On-call rota per team."
  type        = map(list(string))
  default = {
    payments = ["ana", "ben"]
    platform = ["chen", "ana"]
    data     = ["dev"]
  }
}

locals {
  tags = merge(var.default_tags, var.tags)
}

output "allowed_cidrs" {
  value = sort(distinct(concat(var.office_cidrs, var.vpn_cidrs)))
}

output "duplicated_cidrs" {
  value = sort(setintersection(var.office_cidrs, var.vpn_cidrs))
}

output "tags" {
  value = local.tags
}

output "tag_keys" {
  value = keys(local.tags)
}

output "instance_type" {
  value = lookup(var.instance_types, var.environment, "t3.micro")
}

output "subnets" {
  value = zipmap(var.subnet_names, var.subnet_cidrs)
}

output "zone_for_instance" {
  value = element(var.zones, var.instance_index)
}

output "primary_zones" {
  value = slice(var.zones, 0, 2)
}

output "on_call_engineers" {
  value = sort(distinct(flatten(values(var.on_call))))
}
