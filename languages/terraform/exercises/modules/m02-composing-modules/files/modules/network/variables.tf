variable "name" {
  description = "Name of the network, such as \"shop\"."
  type        = string
}

variable "cidr_block" {
  description = "Address range of the whole network, such as \"10.0.0.0/16\"."
  type        = string

  validation {
    condition     = can(cidrhost(var.cidr_block, 0))
    error_message = "cidr_block must be an IPv4 range such as \"10.0.0.0/16\"."
  }
}

variable "zones" {
  description = "Availability zones. The network gets one subnet in each, in this order."
  type        = list(string)

  validation {
    condition     = length(var.zones) > 0
    error_message = "Give at least one zone."
  }
}
