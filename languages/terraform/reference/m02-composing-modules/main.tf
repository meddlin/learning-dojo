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

module "network" {
  source = "./modules/network"

  name       = var.name
  cidr_block = var.cidr_block
  zones      = var.zones
}

module "database" {
  source = "./modules/database"

  name       = "${var.name}-db"
  subnet_ids = module.network.subnet_ids
}

module "app" {
  source = "./modules/app"

  name              = var.name
  network_id        = module.network.id
  subnet_ids        = module.network.subnet_ids
  database_endpoint = module.database.endpoint
}

output "network_id" {
  description = "Id of the network."
  value       = module.network.id
}

output "subnet_ids" {
  description = "Ids of the network's subnets."
  value       = module.network.subnet_ids
}

output "database_endpoint" {
  description = "Where the database answers."
  value       = module.database.endpoint
}

output "database_subnet_ids" {
  description = "Subnets the database was placed in."
  value       = module.database.subnet_ids
}

output "app_url" {
  description = "Where the application answers."
  value       = module.app.url
}

output "app_settings" {
  description = "What the application was deployed with."
  value       = module.app.settings
}
