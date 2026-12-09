# Firewall rules

## Concept

The security team wants firewall rules kept as data: one `terraform.tfvars` listing every security group and its rules, reviewed line by line in pull requests. Terraform turns it into one rule resource per CIDR block, because AWS's current rule resources take exactly one range each:

```hcl
resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = local.ingress_rules

  security_group_id = aws_security_group.this[each.value.group].id
  ip_protocol       = each.value.protocol
  from_port         = each.value.from_port
  to_port           = each.value.to_port
  cidr_ipv4         = each.value.cidr
}
```

The previous version used `count` over a list, and two things went wrong. Inserting a rule at the top of a group shifted every rule after it, so a one-line change planned twenty replacements (and a moment in which traffic was dropped). And nobody could answer "what is open to the internet?" without reading the whole file.

The design choices:

**Flatten nested data into one map.** `for_each` needs one element per resource, but people describe firewalls as groups that hold rules that hold ranges. Nested `for` expressions build a list of lists, `flatten` makes it one list, and a last `for` turns that into a map:

```hcl
locals {
  teams = {
    platform = { members = ["ada", "lin"] }
    data     = { members = ["sam"] }
  }

  memberships = {
    for m in flatten([
      for team, t in local.teams : [
        for user in t.members : { team = team, user = user }
      ]
    ]) : "${m.team}/${m.user}" => m
  }
  # { "data/sam" = {...}, "platform/ada" = {...}, "platform/lin" = {...} }
}
```

**Key things by what they are, not where they are.** A key built from the fields that identify a rule (group, direction, protocol, ports, range) stays the same when other rules come and go, so Terraform only touches the rule that changed. If two entries produce the same key, Terraform stops with a duplicate key error, which is what you want: they are the same rule written twice.

**Validate the whole structure, one rule per check.** A condition like `alltrue(flatten([for ... : [for ... : <check>]]))` tests every rule in every group; separate `validation` blocks give separate, specific messages.

**Refer across `for_each`.** Each rule finds its group by the group's key, `terraform_data.group[each.value.group].id`, just as the AWS rule above finds `aws_security_group.this[...]`.

**Answer the reviewers' questions with outputs.** A count per group (an empty group is worth seeing too), the list of rules open to the world, and a summary a pipeline can post on the pull request (`terraform output -json summary`). Egress to `0.0.0.0/0` is normal; **ingress** from it is what reviewers look for.

## Your task

The starter declares `security_groups`, a map of groups like the one in `terraform.tfvars`: each group has an optional `description` and a list of `rules`, and each rule has `direction`, `protocol`, `from_port`, `to_port` and `cidrs` (a list). In `main.tf`:

1. Add four `validation` blocks to `security_groups`, each checking every rule of every group: `direction` is `"ingress"` or `"egress"`; `protocol` is `"tcp"`, `"udp"` or `"icmp"`; `0 <= from_port <= to_port <= 65535`; every CIDR is an IPv4 CIDR block (`can(cidrnetmask(c))` is true for one).
2. Resource `terraform_data.group`: one per group (`for_each` over `security_groups`), with `input = { name = <the group's key>, description = <its description> }`.
3. A local map with one entry per group, rule and CIDR, keyed `"<group>:<direction>:<protocol>:<from_port>-<to_port>:<cidr>"`, whose value is `{ group, direction, protocol, from_port, to_port, cidr }`. For example `"web:ingress:tcp:22-22:10.0.0.0/8" = { group = "web", direction = "ingress", protocol = "tcp", from_port = 22, to_port = 22, cidr = "10.0.0.0/8" }`. The tfvars in your folder give 5 entries.
4. Resource `terraform_data.rule`: `for_each` over that map, with `input` set to the entry plus `group_id`, the `id` of its group's `terraform_data.group`.
5. Output `rule_ids`: a map from each rule's key to its `terraform_data.rule` id.
6. Output `rule_count_by_group`: a map from every group to its number of entries, including groups without rules: `{ batch = 0, db = 1, web = 4 }`.
7. Output `open_to_world`: the keys of the **ingress** entries whose CIDR is `"0.0.0.0/0"`, in key order: `["web:ingress:tcp:443-443:0.0.0.0/0"]`.
8. Output `summary`: an object of counts, `{ groups = 3, rules = 5, ingress = 4, egress = 1, open_to_world = 1 }`.

## Try it

Press **Run**, then `terraform state list` in a terminal: every rule's address says what it is. Add a rule for port 80 at the **top** of web's list in `terraform.tfvars` and Run again: the plan adds one resource and changes nothing else.

To see what the keys save you from, key the map by position for a moment (`{ for i, r in <your flat list> : tostring(i) => r }`), Run, insert another rule at the top, and read the plan. Put your keys back afterwards.
