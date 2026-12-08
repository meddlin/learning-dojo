# A run with expect_failures = [var.x] passes only when var.x's validation rejects the value.

run "accepts_valid_input_up_to_the_limits" {
  variables {
    name           = "billing-api-eu-west1"
    environment    = "prod"
    cidr_block     = "172.16.0.0/12"
    instance_count = 10
    owner          = "data"
  }

  assert {
    condition     = jsonencode(output.service) == jsonencode({ name = "billing-api-eu-west1", environment = "prod", cidr_block = "172.16.0.0/12", instance_count = 10, owner = "data" })
    error_message = "A 20-character name and instance_count = 10 are allowed. Expected service to hold the values passed in, got ${jsonencode(output.service)}."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}

run "rejects_capitals_and_underscores_in_names" {
  command = plan

  variables {
    name = "Web_1"
  }

  expect_failures = [var.name]
}

run "rejects_names_longer_than_20_characters" {
  command = plan

  variables {
    name = "billing-api-eu-west-1"
  }

  expect_failures = [var.name]
}

run "rejects_a_malformed_cidr_block" {
  command = plan

  variables {
    cidr_block = "10.0.0.0/33"
  }

  expect_failures = [var.cidr_block]
}

run "rejects_a_fractional_instance_count" {
  command = plan

  variables {
    instance_count = 2.5
  }

  expect_failures = [var.instance_count]
}

run "rejects_more_than_10_instances" {
  command = plan

  variables {
    instance_count = 11
  }

  expect_failures = [var.instance_count]
}

run "null_owner_means_the_default" {
  variables {
    owner = null
  }

  assert {
    condition     = output.service.owner == "platform"
    error_message = "With owner = null, expected the default \"platform\" (a non-nullable variable uses its default instead of null), got ${jsonencode(output.service.owner)}."
  }
}
