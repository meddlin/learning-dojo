# Every run block uses these values unless it sets its own.
variables {
  vpc_cidr = "10.0.0.0/16"
  azs      = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
  tiers = [
    { name = "public", prefix_length = 24 },
    { name = "private", prefix_length = 20 },
    { name = "data", prefix_length = 24 },
  ]
}

run "gives_each_tier_a_quarter_of_the_vpc" {
  assert {
    condition = jsonencode(output.tier_blocks) == jsonencode({
      data    = "10.0.128.0/18"
      private = "10.0.64.0/18"
      public  = "10.0.0.0/18"
    })
    error_message = "Tier 0 (public) gets the first quarter of 10.0.0.0/16, tier 1 (private) the second, tier 2 (data) the third: expected {data = \"10.0.128.0/18\", private = \"10.0.64.0/18\", public = \"10.0.0.0/18\"}, got ${jsonencode(output.tier_blocks)}."
  }
}

run "plans_exact_cidrs_for_every_subnet" {
  assert {
    condition = jsonencode(try({ for key, s in output.subnets : key => s.cidr }, null)) == jsonencode({
      "data-eu-west-1a"    = "10.0.128.0/24"
      "data-eu-west-1b"    = "10.0.129.0/24"
      "data-eu-west-1c"    = "10.0.130.0/24"
      "private-eu-west-1a" = "10.0.64.0/20"
      "private-eu-west-1b" = "10.0.80.0/20"
      "private-eu-west-1c" = "10.0.96.0/20"
      "public-eu-west-1a"  = "10.0.0.0/24"
      "public-eu-west-1b"  = "10.0.1.0/24"
      "public-eu-west-1c"  = "10.0.2.0/24"
    })
    error_message = "Expected public 10.0.0.0/24, 10.0.1.0/24, 10.0.2.0/24; private 10.0.64.0/20, 10.0.80.0/20, 10.0.96.0/20; data 10.0.128.0/24, 10.0.129.0/24, 10.0.130.0/24 (keys \"<tier>-<az>\"). Got these CIDRs: ${jsonencode(try({ for key, s in output.subnets : key => s.cidr }, output.subnets))}."
  }
}

run "records_the_tier_and_az_of_each_subnet" {
  assert {
    condition     = jsonencode(try(output.subnets["data-eu-west-1c"], null)) == jsonencode({ az = "eu-west-1c", cidr = "10.0.130.0/24", tier = "data" })
    error_message = "Expected subnets[\"data-eu-west-1c\"] to be {az = \"eu-west-1c\", cidr = \"10.0.130.0/24\", tier = \"data\"}, got ${jsonencode(try(output.subnets["data-eu-west-1c"], null))}."
  }
}

run "lists_cidrs_by_tier_in_az_order" {
  variables {
    azs = ["eu-west-1c", "eu-west-1a", "eu-west-1b"]
  }

  assert {
    condition = jsonencode(output.cidrs_by_tier) == jsonencode({
      data    = ["10.0.128.0/24", "10.0.129.0/24", "10.0.130.0/24"]
      private = ["10.0.64.0/20", "10.0.80.0/20", "10.0.96.0/20"]
      public  = ["10.0.0.0/24", "10.0.1.0/24", "10.0.2.0/24"]
    })
    error_message = "With azs [\"eu-west-1c\", \"eu-west-1a\", \"eu-west-1b\"], eu-west-1c is position 0, so it gets each tier's first subnet. Expected each tier's CIDRs in the order of azs (not sorted by key): {data = [\"10.0.128.0/24\", \"10.0.129.0/24\", \"10.0.130.0/24\"], private = [\"10.0.64.0/20\", \"10.0.80.0/20\", \"10.0.96.0/20\"], public = [\"10.0.0.0/24\", \"10.0.1.0/24\", \"10.0.2.0/24\"]}; got ${jsonencode(output.cidrs_by_tier)}."
  }
}

run "creates_one_terraform_data_per_subnet" {
  assert {
    condition     = jsonencode(try(keys(terraform_data.subnet), null)) == jsonencode(["data-eu-west-1a", "data-eu-west-1b", "data-eu-west-1c", "private-eu-west-1a", "private-eu-west-1b", "private-eu-west-1c", "public-eu-west-1a", "public-eu-west-1b", "public-eu-west-1c"])
    error_message = "Expected one terraform_data.subnet per subnet, keyed \"<tier>-<az>\" (9 in all), got ${jsonencode(try(keys(terraform_data.subnet), "a list: use for_each over a map, not count"))}."
  }

  assert {
    condition     = jsonencode(try(terraform_data.subnet["private-eu-west-1b"].output, null)) == jsonencode({ az = "eu-west-1b", cidr = "10.0.80.0/20", tier = "private" })
    error_message = "Expected terraform_data.subnet[\"private-eu-west-1b\"] to have input {az = \"eu-west-1b\", cidr = \"10.0.80.0/20\", tier = \"private\"}, got ${jsonencode(try(terraform_data.subnet["private-eu-west-1b"].output, null))}."
  }
}

run "plans_a_smaller_vpc_with_other_tiers" {
  variables {
    vpc_cidr = "172.16.0.0/20"
    azs      = ["us-east-1a", "us-east-1b"]
    tiers = [
      { name = "web", prefix_length = 24 },
      { name = "app", prefix_length = 23 },
      { name = "db", prefix_length = 26 },
    ]
  }

  assert {
    condition = jsonencode(try({ for key, s in output.subnets : key => s.cidr }, null)) == jsonencode({
      "app-us-east-1a" = "172.16.4.0/23"
      "app-us-east-1b" = "172.16.6.0/23"
      "db-us-east-1a"  = "172.16.8.0/26"
      "db-us-east-1b"  = "172.16.8.64/26"
      "web-us-east-1a" = "172.16.0.0/24"
      "web-us-east-1b" = "172.16.1.0/24"
    })
    error_message = "For 172.16.0.0/20, the tier blocks are /22s: web gets 172.16.0.0/22, app 172.16.4.0/22 and db 172.16.8.0/22. Expected web 172.16.0.0/24 and 172.16.1.0/24, app 172.16.4.0/23 and 172.16.6.0/23, db 172.16.8.0/26 and 172.16.8.64/26; got ${jsonencode(try({ for key, s in output.subnets : key => s.cidr }, output.subnets))}."
  }
}

run "starts_with_two_azs" {
  variables {
    azs = ["eu-west-1a", "eu-west-1b"]
  }

  assert {
    condition     = try(length(output.subnets), 0) == 6
    error_message = "With 2 availability zones and 3 tiers, expected 6 subnets, got ${jsonencode(output.subnets)}."
  }
}

run "adding_an_az_keeps_existing_cidrs" {
  variables {
    azs = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
  }

  assert {
    condition     = try(length(output.subnets), 0) == 9
    error_message = "With 3 availability zones and 3 tiers, expected 9 subnets, got ${jsonencode(output.subnets)}."
  }

  assert {
    condition     = alltrue(try([for key, s in run.starts_with_two_azs.subnets : try(output.subnets[key].cidr, null) == s.cidr], [false]))
    error_message = "Adding eu-west-1c must not move any existing subnet. Before: ${jsonencode(try({ for key, s in run.starts_with_two_azs.subnets : key => s.cidr }, null))}. After: ${jsonencode(try({ for key, s in output.subnets : key => s.cidr }, null))}."
  }
}

run "rejects_azs_that_do_not_fit" {
  command = plan

  variables {
    azs = ["eu-west-1a", "eu-west-1b", "eu-west-1c", "eu-west-1d", "eu-west-1e"]
  }

  # A /18 tier block holds only four /20 subnets, so the private tier cannot have five.
  expect_failures = [var.tiers]
}

run "rejects_a_tier_bigger_than_its_block" {
  command = plan

  variables {
    tiers = [
      { name = "everything", prefix_length = 17 },
    ]
  }

  # Each tier's block is a /18 of the /16, so a /17 subnet cannot fit in it.
  expect_failures = [var.tiers]
}
