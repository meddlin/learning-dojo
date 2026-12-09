# Firewall rules: a nested description of security groups, flattened into one
# resource per group, direction, protocol, port range and CIDR block.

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

  validation {
    condition     = alltrue(flatten([for g in values(var.security_groups) : [for r in g.rules : contains(["ingress", "egress"], r.direction)]]))
    error_message = "Every rule's direction must be \"ingress\" or \"egress\"."
  }

  validation {
    condition     = alltrue(flatten([for g in values(var.security_groups) : [for r in g.rules : contains(["tcp", "udp", "icmp"], r.protocol)]]))
    error_message = "Every rule's protocol must be \"tcp\", \"udp\" or \"icmp\"."
  }

  validation {
    condition     = alltrue(flatten([for g in values(var.security_groups) : [for r in g.rules : 0 <= r.from_port && r.from_port <= r.to_port && r.to_port <= 65535]]))
    error_message = "Every rule needs 0 <= from_port <= to_port <= 65535."
  }

  validation {
    condition     = alltrue(flatten([for g in values(var.security_groups) : [for r in g.rules : [for c in r.cidrs : can(cidrnetmask(c))]]]))
    error_message = "Every CIDR must be an IPv4 CIDR block such as \"10.0.0.0/8\"."
  }
}

locals {
  # One entry per group, rule and CIDR. The key is made of what the rule is,
  # never of its position in a list, so adding or removing a rule leaves the
  # others where they are.
  rules = {
    for r in flatten([
      for group, g in var.security_groups : [
        for rule in g.rules : [
          for cidr in rule.cidrs : {
            group     = group
            direction = rule.direction
            protocol  = rule.protocol
            from_port = rule.from_port
            to_port   = rule.to_port
            cidr      = cidr
          }
        ]
      ]
    ]) : "${r.group}:${r.direction}:${r.protocol}:${r.from_port}-${r.to_port}:${r.cidr}" => r
  }
}

# Stands in for aws_security_group.
resource "terraform_data" "group" {
  for_each = var.security_groups

  input = {
    name        = each.key
    description = each.value.description
  }
}

# Stands in for aws_vpc_security_group_ingress_rule / _egress_rule, which take one CIDR each.
resource "terraform_data" "rule" {
  for_each = local.rules

  input = merge(each.value, { group_id = terraform_data.group[each.value.group].id })
}

output "rule_ids" {
  description = "The id of every rule, by key."
  value       = { for key, r in terraform_data.rule : key => r.id }
}

output "rule_count_by_group" {
  description = "How many rules each group has (one per CIDR)."
  value       = { for group in keys(var.security_groups) : group => length([for r in values(local.rules) : r if r.group == group]) }
}

output "open_to_world" {
  description = "Keys of the ingress rules that admit any address."
  value       = [for key, r in local.rules : key if r.direction == "ingress" && r.cidr == "0.0.0.0/0"]
}

output "summary" {
  description = "Counts for a quick review."
  value = {
    groups        = length(var.security_groups)
    rules         = length(local.rules)
    ingress       = length([for r in values(local.rules) : r if r.direction == "ingress"])
    egress        = length([for r in values(local.rules) : r if r.direction == "egress"])
    open_to_world = length([for r in values(local.rules) : r if r.direction == "ingress" && r.cidr == "0.0.0.0/0"])
  }
}
