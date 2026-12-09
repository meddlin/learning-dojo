# Providers: declare what you need, pin how new it may be, and use it.

# TODO: a terraform block
#       - Terraform 1.11 or newer
#       - the provider hashicorp/random, any 3.x release from 3.6 on, under the local name "random"

variable "environment" {
  description = "Environment name, used as the server name's prefix."
  type        = string
  default     = "dev"
}

variable "image_id" {
  description = "The machine image the server is built from."
  type        = string
  default     = "ami-0a1b2c3d4e5f60718"
}

variable "zones" {
  description = "Zones the service may run in."
  type        = list(string)
  default     = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
}

# TODO: resource "random_pet" "server_name"     prefixed with the environment; a new image_id gives a new name
# TODO: resource "random_integer" "port"        8000 to 8999
# TODO: resource "random_shuffle" "zones"       two of var.zones

output "server_name" {
  description = "The server's generated name."
  value       = null # TODO
}

output "port" {
  description = "The port the service listens on."
  value       = null # TODO
}

output "chosen_zones" {
  description = "The two zones picked for the service."
  value       = null # TODO
}
