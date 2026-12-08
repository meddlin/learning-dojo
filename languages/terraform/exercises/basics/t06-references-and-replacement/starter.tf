# References between resources, and update in place versus replacement.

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

# TODO: resource "terraform_data" "network"
#       input = { cidr = <the network CIDR> }; a new CIDR updates it in place

# TODO: resource "terraform_data" "server"
#       input = { name = <the server name>, network_id = <the network's id> }
#       a new name updates it in place; a new image version replaces it

output "network_id" {
  value = null # TODO: the network's id
}

output "server_id" {
  value = null # TODO: the server's id
}
