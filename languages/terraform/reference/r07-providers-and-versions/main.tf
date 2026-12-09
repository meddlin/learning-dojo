terraform {
  required_version = ">= 1.11"

  required_providers {
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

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

# A new image means a new server, so it gets a new name.
resource "random_pet" "server_name" {
  prefix = var.environment

  keepers = {
    image_id = var.image_id
  }
}

resource "random_integer" "port" {
  min = 8000
  max = 8999
}

resource "random_shuffle" "zones" {
  input        = var.zones
  result_count = 2
}

output "server_name" {
  description = "The server's generated name."
  value       = random_pet.server_name.id
}

output "port" {
  description = "The port the service listens on."
  value       = random_integer.port.result
}

output "chosen_zones" {
  description = "The two zones picked for the service."
  value       = random_shuffle.zones.result
}
