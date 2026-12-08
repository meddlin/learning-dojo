# Build on the network team's state: state/network-dev.tfstate and state/network-prod.tfstate.

variable "environment" {
  description = "Which environment's network to build in: dev or prod."
  type        = string
  default     = "dev"

  # TODO: a validation block that accepts only "dev" and "prod"
}

# TODO: data "terraform_remote_state" "network"
#       backend "local", reading state/network-<environment>.tfstate
#       (dev's state has no flow_logs_bucket output yet)

# TODO: resource "terraform_data" "app_server"
#       one per private subnet, keyed by zone, with input = { vpc_id, subnet_id }

output "vpc_id" {
  description = "The VPC to build in."
  value       = null # TODO: the vpc_id output of the network state
}

# TODO: output "app_subnet_ids"    the private subnets' ids, in zone order
# TODO: output "db_ingress_cidrs"  the private subnets' CIDR blocks, in zone order
# TODO: output "flow_logs_bucket"  the network state's flow_logs_bucket, or null
