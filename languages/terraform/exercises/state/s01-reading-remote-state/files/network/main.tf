# The network team's configuration: a stand-in that only has outputs.
# In real life this would create the VPC and subnets (aws_vpc, aws_subnet).
#
# Its state files in ../state/ were made with
#   terraform -chdir=network init
#   terraform -chdir=network apply -var environment=dev  -state=../state/network-dev.tfstate
#   terraform -chdir=network apply -var environment=prod -state=../state/network-prod.tfstate
#
# flow_logs_bucket was added after dev was last applied, so only prod's state has it.

variable "environment" {
  description = "dev or prod."
  type        = string
}

locals {
  networks = {
    dev = {
      vpc_id   = "vpc-0d3f5a1b2c4e6a7b8"
      vpc_cidr = "10.10.0.0/16"
      private_subnets = {
        "eu-west-1a" = { id = "subnet-0a1b2c3d4e5f60718", cidr = "10.10.1.0/24" }
        "eu-west-1b" = { id = "subnet-0b2c3d4e5f6071829", cidr = "10.10.2.0/24" }
      }
    }
    prod = {
      vpc_id   = "vpc-0f9e8d7c6b5a49382"
      vpc_cidr = "10.20.0.0/16"
      private_subnets = {
        "eu-west-1a" = { id = "subnet-0c4d5e6f708192a3b", cidr = "10.20.1.0/24" }
        "eu-west-1b" = { id = "subnet-0d5e6f708192a3b4c", cidr = "10.20.2.0/24" }
        "eu-west-1c" = { id = "subnet-0e6f708192a3b4c5d", cidr = "10.20.3.0/24" }
      }
    }
  }
  network = local.networks[var.environment]
}

output "vpc_id" {
  description = "The VPC every application team builds in."
  value       = local.network.vpc_id
}

output "vpc_cidr" {
  description = "The VPC's address range."
  value       = local.network.vpc_cidr
}

output "private_subnets" {
  description = "Private subnets by availability zone: id and CIDR block."
  value       = local.network.private_subnets
}

output "flow_logs_bucket" {
  description = "Bucket that receives the VPC's flow logs."
  value       = "acme-${var.environment}-vpc-flow-logs"
}
