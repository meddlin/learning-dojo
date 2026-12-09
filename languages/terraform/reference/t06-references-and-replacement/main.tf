variable "network_cidr" {
  description = "Address range of the network."
  type        = string
  default     = "10.0.0.0/16"
}

variable "server_name" {
  description = "Name of the server."
  type        = string
  default     = "web-1"
}

variable "image_version" {
  description = "Version of the machine image the server runs."
  type        = string
  default     = "v1"
}

resource "terraform_data" "network" {
  input = {
    cidr = var.network_cidr
  }
}

resource "terraform_data" "server" {
  # The reference to the network's id makes the server depend on the network.
  input = {
    name       = var.server_name
    network_id = terraform_data.network.id
  }

  # A new image needs a new server.
  triggers_replace = var.image_version
}

output "network_id" {
  value = terraform_data.network.id
}

output "server_id" {
  value = terraform_data.server.id
}
