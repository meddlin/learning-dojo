# Every run block uses these groups unless it sets its own: 5 rules in all
# (web: 443 from anywhere, 22 from two ranges, all TCP out; db: 5432 from one range).
variables {
  security_groups = {
    web = {
      description = "Public web servers"
      rules = [
        { direction = "ingress", protocol = "tcp", from_port = 443, to_port = 443, cidrs = ["0.0.0.0/0"] },
        { direction = "ingress", protocol = "tcp", from_port = 22, to_port = 22, cidrs = ["10.0.0.0/8", "192.168.10.0/24"] },
        { direction = "egress", protocol = "tcp", from_port = 0, to_port = 65535, cidrs = ["0.0.0.0/0"] },
      ]
    }
    db = {
      description = "PostgreSQL"
      rules = [
        { direction = "ingress", protocol = "tcp", from_port = 5432, to_port = 5432, cidrs = ["10.0.1.0/24"] },
      ]
    }
    batch = {
      rules = []
    }
  }
}

run "gives_every_cidr_of_every_rule_its_own_key" {
  assert {
    condition = jsonencode(try(keys(terraform_data.rule), null)) == jsonencode([
      "db:ingress:tcp:5432-5432:10.0.1.0/24",
      "web:egress:tcp:0-65535:0.0.0.0/0",
      "web:ingress:tcp:22-22:10.0.0.0/8",
      "web:ingress:tcp:22-22:192.168.10.0/24",
      "web:ingress:tcp:443-443:0.0.0.0/0",
    ])
    error_message = "Expected one terraform_data.rule per group, rule and CIDR, keyed \"<group>:<direction>:<protocol>:<from_port>-<to_port>:<cidr>\": db:ingress:tcp:5432-5432:10.0.1.0/24, web:egress:tcp:0-65535:0.0.0.0/0, web:ingress:tcp:22-22:10.0.0.0/8, web:ingress:tcp:22-22:192.168.10.0/24, web:ingress:tcp:443-443:0.0.0.0/0. Got ${jsonencode(try(keys(terraform_data.rule), "a list: use for_each over a map, not count"))}."
  }
}

run "links_each_rule_to_its_group" {
  assert {
    condition = jsonencode(try(terraform_data.rule["web:ingress:tcp:22-22:10.0.0.0/8"].output, null)) == jsonencode({
      cidr      = "10.0.0.0/8"
      direction = "ingress"
      from_port = 22
      group     = "web"
      group_id  = terraform_data.group["web"].id
      protocol  = "tcp"
      to_port   = 22
    })
    error_message = "Expected terraform_data.rule[\"web:ingress:tcp:22-22:10.0.0.0/8\"] to have input {cidr = \"10.0.0.0/8\", direction = \"ingress\", from_port = 22, group = \"web\", group_id = <terraform_data.group[\"web\"].id>, protocol = \"tcp\", to_port = 22}; got ${jsonencode(try(terraform_data.rule["web:ingress:tcp:22-22:10.0.0.0/8"].output, null))} (the web group's id is ${jsonencode(terraform_data.group["web"].id)})."
  }
}

run "counts_rules_per_group_including_empty_groups" {
  assert {
    condition     = jsonencode(output.rule_count_by_group) == jsonencode({ batch = 0, db = 1, web = 4 })
    error_message = "Each CIDR counts as one rule, and a group without rules still appears: expected {batch = 0, db = 1, web = 4}, got ${jsonencode(output.rule_count_by_group)}."
  }
}

run "lists_ingress_rules_open_to_the_world" {
  assert {
    condition     = jsonencode(output.open_to_world) == jsonencode(["web:ingress:tcp:443-443:0.0.0.0/0"])
    error_message = "Only ingress rules from 0.0.0.0/0 count (egress to anywhere is normal): expected [\"web:ingress:tcp:443-443:0.0.0.0/0\"], got ${jsonencode(output.open_to_world)}."
  }
}

run "summarises_the_rule_set" {
  assert {
    condition     = jsonencode(output.summary) == jsonencode({ egress = 1, groups = 3, ingress = 4, open_to_world = 1, rules = 5 })
    error_message = "Expected summary {egress = 1, groups = 3, ingress = 4, open_to_world = 1, rules = 5}, got ${jsonencode(output.summary)}."
  }
}

run "applies_the_original_rules" {
  assert {
    condition     = try(length(output.rule_ids), 0) == 5
    error_message = "Expected rule_ids to have the 5 rules' ids, got ${jsonencode(output.rule_ids)}."
  }
}

run "adding_a_rule_keeps_existing_ids" {
  # The same groups, with a new rule at the top of web's list.
  variables {
    security_groups = {
      web = {
        description = "Public web servers"
        rules = [
          { direction = "ingress", protocol = "tcp", from_port = 80, to_port = 80, cidrs = ["0.0.0.0/0"] },
          { direction = "ingress", protocol = "tcp", from_port = 443, to_port = 443, cidrs = ["0.0.0.0/0"] },
          { direction = "ingress", protocol = "tcp", from_port = 22, to_port = 22, cidrs = ["10.0.0.0/8", "192.168.10.0/24"] },
          { direction = "egress", protocol = "tcp", from_port = 0, to_port = 65535, cidrs = ["0.0.0.0/0"] },
        ]
      }
      db = {
        description = "PostgreSQL"
        rules = [
          { direction = "ingress", protocol = "tcp", from_port = 5432, to_port = 5432, cidrs = ["10.0.1.0/24"] },
        ]
      }
      batch = {
        rules = []
      }
    }
  }

  assert {
    condition     = try(length(output.rule_ids), 0) == 6
    error_message = "With a port 80 rule added, expected 6 rules, got ${jsonencode(output.rule_ids)}."
  }

  assert {
    condition     = alltrue(try([for key, id in run.applies_the_original_rules.rule_ids : try(output.rule_ids[key], null) == id], [false]))
    error_message = "Adding a rule must leave the other rules alone (same keys, same ids). Before: ${jsonencode(run.applies_the_original_rules.rule_ids)}. After: ${jsonencode(output.rule_ids)}."
  }
}

run "rejects_an_unknown_protocol" {
  command = plan

  variables {
    security_groups = {
      web = {
        rules = [
          { direction = "ingress", protocol = "http", from_port = 80, to_port = 80, cidrs = ["0.0.0.0/0"] },
        ]
      }
    }
  }

  expect_failures = [var.security_groups]
}

run "rejects_a_reversed_port_range" {
  command = plan

  variables {
    security_groups = {
      web = {
        rules = [
          { direction = "ingress", protocol = "tcp", from_port = 8443, to_port = 8000, cidrs = ["10.0.0.0/8"] },
        ]
      }
    }
  }

  expect_failures = [var.security_groups]
}

run "rejects_an_invalid_cidr" {
  command = plan

  variables {
    security_groups = {
      web = {
        rules = [
          { direction = "ingress", protocol = "tcp", from_port = 22, to_port = 22, cidrs = ["10.0.0.0/33"] },
        ]
      }
    }
  }

  expect_failures = [var.security_groups]
}
