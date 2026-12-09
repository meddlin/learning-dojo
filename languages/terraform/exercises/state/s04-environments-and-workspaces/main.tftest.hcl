# terraform test always runs in the "default" workspace.

run "defaults_to_dev_in_the_default_workspace" {
  assert {
    condition     = output.environment == "dev"
    error_message = "With environment unset, in the \"default\" workspace, expected environment \"dev\", got ${jsonencode(output.environment)}."
  }
}

run "looks_up_the_dev_settings" {
  assert {
    condition     = jsonencode(output.settings) == jsonencode({ backups = false, instance_count = 1, instance_type = "t3.small" })
    error_message = "With environment unset, expected the dev settings {backups = false, instance_count = 1, instance_type = \"t3.small\"}, got ${jsonencode(output.settings)}."
  }

  assert {
    condition     = jsonencode(output.server_names) == jsonencode(["shop-dev-1"])
    error_message = "With environment unset, expected one server: server_names [\"shop-dev-1\"], got ${jsonencode(output.server_names)}."
  }
}

run "the_environment_variable_wins" {
  variables {
    environment = "staging"
  }

  assert {
    condition     = output.environment == "staging"
    error_message = "With environment = \"staging\", expected environment \"staging\", got ${jsonencode(output.environment)}."
  }

  assert {
    condition     = jsonencode(output.settings) == jsonencode({ backups = true, instance_count = 2, instance_type = "t3.medium" })
    error_message = "With environment = \"staging\", expected the staging settings {backups = true, instance_count = 2, instance_type = \"t3.medium\"}, got ${jsonencode(output.settings)}."
  }
}

run "prod_gets_three_large_servers" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = jsonencode(output.server_names) == jsonencode(["shop-prod-1", "shop-prod-2", "shop-prod-3"])
    error_message = "With environment = \"prod\", expected server_names [\"shop-prod-1\", \"shop-prod-2\", \"shop-prod-3\"] (numbered from 1), got ${jsonencode(output.server_names)}."
  }

  assert {
    condition     = jsonencode(terraform_data.server[*].output.instance_type) == jsonencode(["m6i.large", "m6i.large", "m6i.large"])
    error_message = "With environment = \"prod\", expected every server's instance_type to be \"m6i.large\", got ${jsonencode(terraform_data.server[*].output.instance_type)}."
  }
}

run "prod_settings_include_backups" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = jsonencode(output.settings) == jsonencode({ backups = true, instance_count = 3, instance_type = "m6i.large" })
    error_message = "With environment = \"prod\", expected the prod settings {backups = true, instance_count = 3, instance_type = \"m6i.large\"}, got ${jsonencode(output.settings)}."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "qa"
  }

  expect_failures = [var.environment]
}
