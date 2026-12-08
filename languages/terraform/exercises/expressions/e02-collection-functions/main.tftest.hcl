run "allows_each_office_and_vpn_range_once" {
  assert {
    condition     = jsonencode(output.allowed_cidrs) == jsonencode(["10.8.0.0/16", "198.51.100.0/24", "203.0.113.0/24"])
    error_message = "Expected allowed_cidrs [\"10.8.0.0/16\", \"198.51.100.0/24\", \"203.0.113.0/24\"] (both lists, each range once, sorted), got ${jsonencode(output.allowed_cidrs)}."
  }
}

run "reports_ranges_listed_in_both" {
  variables {
    office_cidrs = ["203.0.113.0/24", "198.51.100.0/24", "192.0.2.0/24"]
    vpn_cidrs    = ["192.0.2.0/24", "10.8.0.0/16", "203.0.113.0/24"]
  }

  assert {
    condition     = jsonencode(output.duplicated_cidrs) == jsonencode(["192.0.2.0/24", "203.0.113.0/24"])
    error_message = "With 192.0.2.0/24 and 203.0.113.0/24 in both lists, expected duplicated_cidrs [\"192.0.2.0/24\", \"203.0.113.0/24\"], got ${jsonencode(output.duplicated_cidrs)}."
  }
}

run "project_tags_win_over_default_tags" {
  assert {
    condition     = jsonencode(output.tags) == jsonencode({ cost_centre = "cc-1042", managed_by = "terraform", team = "payments" })
    error_message = "Expected tags {cost_centre = \"cc-1042\", managed_by = \"terraform\", team = \"payments\"} (team comes from var.tags), got ${jsonencode(output.tags)}."
  }

  assert {
    condition     = jsonencode(output.tag_keys) == jsonencode(["cost_centre", "managed_by", "team"])
    error_message = "Expected tag_keys [\"cost_centre\", \"managed_by\", \"team\"], got ${jsonencode(output.tag_keys)}."
  }
}

run "looks_up_the_instance_type_for_the_environment" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = output.instance_type == "m6i.large"
    error_message = "With environment \"prod\", expected instance_type \"m6i.large\", got ${jsonencode(output.instance_type)}."
  }
}

run "falls_back_to_a_default_instance_type" {
  variables {
    environment = "dev"
  }

  assert {
    condition     = output.instance_type == "t3.micro"
    error_message = "instance_types has no \"dev\" key, so expected instance_type \"t3.micro\", got ${jsonencode(output.instance_type)}."
  }
}

run "pairs_subnet_names_with_ranges" {
  assert {
    condition     = jsonencode(output.subnets) == jsonencode({ data = "10.0.2.0/24", private = "10.0.1.0/24", public = "10.0.0.0/24" })
    error_message = "Expected subnets {data = \"10.0.2.0/24\", private = \"10.0.1.0/24\", public = \"10.0.0.0/24\"}, got ${jsonencode(output.subnets)}."
  }
}

run "spreads_instances_over_the_zones" {
  variables {
    zones          = ["us-east-1a", "us-east-1b", "us-east-1c", "us-east-1d"]
    instance_index = 6
  }

  assert {
    condition     = output.zone_for_instance == "us-east-1c"
    error_message = "With four zones, instance 6 goes round once and lands on index 2: expected \"us-east-1c\", got ${jsonencode(output.zone_for_instance)}."
  }

  assert {
    condition     = jsonencode(output.primary_zones) == jsonencode(["us-east-1a", "us-east-1b"])
    error_message = "Expected primary_zones [\"us-east-1a\", \"us-east-1b\"], got ${jsonencode(output.primary_zones)}."
  }
}

run "lists_each_on_call_engineer_once" {
  assert {
    condition     = jsonencode(output.on_call_engineers) == jsonencode(["ana", "ben", "chen", "dev"])
    error_message = "Expected on_call_engineers [\"ana\", \"ben\", \"chen\", \"dev\"] (every rota, each person once, sorted), got ${jsonencode(output.on_call_engineers)}."
  }
}

run "rejects_unknown_environments" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}
