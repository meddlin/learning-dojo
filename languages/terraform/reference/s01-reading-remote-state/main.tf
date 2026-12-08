variable "environment" {
  description = "Which environment's network to build in: dev or prod."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be \"dev\" or \"prod\": the network team publishes no other state."
  }
}

data "terraform_remote_state" "network" {
  backend = "local"

  config = {
    path = "${path.module}/state/network-${var.environment}.tfstate"
  }

  # Outputs the other state may not have yet. Present ones win.
  defaults = {
    flow_logs_bucket = null
  }
}

locals {
  network = data.terraform_remote_state.network.outputs
}

resource "terraform_data" "app_server" {
  for_each = local.network.private_subnets

  input = {
    vpc_id    = local.network.vpc_id
    subnet_id = each.value.id
  }
}

output "vpc_id" {
  description = "The VPC to build in."
  value       = local.network.vpc_id
}

output "app_subnet_ids" {
  description = "Private subnet ids, in zone order."
  value       = [for zone, subnet in local.network.private_subnets : subnet.id]
}

output "db_ingress_cidrs" {
  description = "Address ranges allowed to reach the database: the private subnets."
  value       = [for zone, subnet in local.network.private_subnets : subnet.cidr]
}

output "flow_logs_bucket" {
  description = "Where the VPC's flow logs go, or null when the network state does not say."
  value       = local.network.flow_logs_bucket
}
