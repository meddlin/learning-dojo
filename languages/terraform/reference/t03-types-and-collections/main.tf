variable "ports" {
  description = "Ports the service listens on."
  type        = list(number)
  default     = [80, 443]
}

variable "tags" {
  description = "Labels attached to everything."
  type        = map(string)
  default = {
    env  = "dev"
    team = "platform"
  }
}

variable "zones" {
  description = "Availability zones to spread across."
  type        = set(string)
  default     = ["eu-west-1a", "eu-west-1b"]
}

variable "server" {
  description = "The server to describe."
  type = object({
    name   = string
    cpus   = number
    public = bool
  })
  default = {
    name   = "web-1"
    cpus   = 2
    public = false
  }
}

output "first_port" {
  value = var.ports[0]
}

output "port_count" {
  value = length(var.ports)
}

output "env" {
  value = var.tags["env"]
}

output "zone_list" {
  value = tolist(var.zones)
}

output "server_label" {
  value = "${var.server.name} (${var.server.cpus} CPUs)"
}

output "is_public" {
  value = var.server.public
}
