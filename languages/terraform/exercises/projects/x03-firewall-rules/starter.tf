# Firewall rules: one resource per group, direction, protocol, port range and CIDR block.
# The rules themselves are in terraform.tfvars.

variable "security_groups" {
  description = "Security groups by name, each with its list of rules."
  type = map(object({
    description = optional(string, "Managed by Terraform")
    rules = list(object({
      direction = string
      protocol  = string
      from_port = number
      to_port   = number
      cidrs     = list(string)
    }))
  }))

  # TODO: validation: every direction is "ingress" or "egress"
  # TODO: validation: every protocol is "tcp", "udp" or "icmp"
  # TODO: validation: 0 <= from_port <= to_port <= 65535
  # TODO: validation: every CIDR is an IPv4 CIDR block
}

locals {
  # TODO: rules: "<group>:<direction>:<protocol>:<from_port>-<to_port>:<cidr>" => { group, direction, protocol, from_port, to_port, cidr }
}

# TODO: resource "terraform_data" "group", one per security group
# TODO: resource "terraform_data" "rule", one per entry of local.rules, with group_id

output "rule_ids" {
  description = "The id of every rule, by key."
  value       = null # TODO
}

output "rule_count_by_group" {
  description = "How many rules each group has (one per CIDR)."
  value       = null # TODO
}

output "open_to_world" {
  description = "Keys of the ingress rules that admit any address."
  value       = null # TODO
}

output "summary" {
  description = "Counts for a quick review."
  value       = null # TODO: { groups, rules, ingress, egress, open_to_world }
}
