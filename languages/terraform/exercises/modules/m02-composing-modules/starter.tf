# Composing modules: a network, a database and an application, wired together.
# The modules are in modules/network, modules/database and modules/app.

variable "name" {
  description = "Name of the whole stack, such as \"shop\"."
  type        = string
  default     = "shop"
}

variable "cidr_block" {
  description = "Address range of the network."
  type        = string
  default     = "10.0.0.0/16"
}

variable "zones" {
  description = "Availability zones to spread across."
  type        = list(string)
  default     = ["eu-west-1a", "eu-west-1b"]
}

# TODO: module "network"   name, cidr_block and zones from the variables
# TODO: module "database"  named "<name>-db", in the network's subnets
# TODO: module "app"       named <name>, in the network, using the database's endpoint

output "network_id" {
  description = "Id of the network."
  value       = null # TODO
}

output "subnet_ids" {
  description = "Ids of the network's subnets."
  value       = null # TODO
}

output "database_endpoint" {
  description = "Where the database answers."
  value       = null # TODO
}

output "database_subnet_ids" {
  description = "Subnets the database was placed in."
  value       = null # TODO
}

output "app_url" {
  description = "Where the application answers."
  value       = null # TODO
}

output "app_settings" {
  description = "What the application was deployed with."
  value       = null # TODO
}
