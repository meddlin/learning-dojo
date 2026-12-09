output "id" {
  description = "Id of the network, as a VPC id would be used."
  value       = terraform_data.vpc.id
}

output "subnet_ids" {
  description = "Ids of the subnets, one per zone, in the order of var.zones."
  value       = terraform_data.subnet[*].id
}

output "subnet_cidrs" {
  description = "Address range of each subnet, in the same order as subnet_ids."
  value       = terraform_data.subnet[*].output.cidr_block
}
