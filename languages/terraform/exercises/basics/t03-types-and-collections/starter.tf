# Types and collections.

variable "ports" {
  description = "Ports the service listens on."
  type        = list(number)
  default     = [80, 443]
}

# TODO: variable "tags"    map(string), default { env = "dev", team = "platform" }
# TODO: variable "zones"   set(string), default ["eu-west-1a", "eu-west-1b"]
# TODO: variable "server"  object with name (string), cpus (number), public (bool)
#                          default { name = "web-1", cpus = 2, public = false }

output "first_port" {
  value = null # TODO: the first element of var.ports
}

# TODO: output "port_count"
# TODO: output "env"
# TODO: output "zone_list"
# TODO: output "server_label"  "<name> (<cpus> CPUs)"
# TODO: output "is_public"
