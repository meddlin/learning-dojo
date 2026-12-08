run "prefix_joins_project_and_environment" {
  assert {
    condition     = output.name_prefix == "shop-dev"
    error_message = "With the defaults, expected name_prefix to be \"shop-dev\", got ${jsonencode(output.name_prefix)}."
  }
}

run "names_follow_the_variables" {
  variables {
    project     = "api"
    environment = "staging"
  }

  assert {
    condition     = output.name_prefix == "api-staging"
    error_message = "With project = \"api\" and environment = \"staging\", expected name_prefix to be \"api-staging\", got ${jsonencode(output.name_prefix)}."
  }

  assert {
    condition     = output.bucket_name == "api-staging-assets"
    error_message = "With project = \"api\" and environment = \"staging\", expected bucket_name to be \"api-staging-assets\" (the prefix, then \"-assets\"), got ${jsonencode(output.bucket_name)}."
  }
}

run "prefix_cannot_be_set_from_outside" {
  # Terraform ignores (with a warning) a test value for a variable the configuration does not declare.
  variables {
    name_prefix = "custom"
  }

  assert {
    condition     = output.name_prefix == "shop-dev"
    error_message = "name_prefix should be a local worked out from project and environment, so passing name_prefix = \"custom\" must change nothing. Expected \"shop-dev\", got ${jsonencode(output.name_prefix)}."
  }
}

run "common_tags_hold_the_managed_tags" {
  assert {
    condition     = jsonencode(output.common_tags) == jsonencode({ environment = "dev", managed_by = "terraform", project = "shop" })
    error_message = "With the defaults, expected common_tags to be {environment = \"dev\", managed_by = \"terraform\", project = \"shop\"}, got ${jsonencode(output.common_tags)}."
  }
}

run "extra_tags_are_added" {
  variables {
    extra_tags = {
      owner       = "ada"
      cost_centre = "cc-42"
    }
  }

  assert {
    condition     = jsonencode(output.common_tags) == jsonencode({ cost_centre = "cc-42", environment = "dev", managed_by = "terraform", owner = "ada", project = "shop" })
    error_message = "With extra_tags = {owner = \"ada\", cost_centre = \"cc-42\"}, expected common_tags to hold those two and the three managed tags, {cost_centre = \"cc-42\", environment = \"dev\", managed_by = \"terraform\", owner = \"ada\", project = \"shop\"}; got ${jsonencode(output.common_tags)}."
  }
}

run "managed_tags_win_over_extra_tags" {
  variables {
    extra_tags = {
      managed_by  = "console"
      environment = "prod"
      owner       = "ada"
    }
  }

  assert {
    condition     = jsonencode(output.common_tags) == jsonencode({ environment = "dev", managed_by = "terraform", owner = "ada", project = "shop" })
    error_message = "An extra tag must not replace a managed one. With extra_tags = {managed_by = \"console\", environment = \"prod\", owner = \"ada\"}, expected {environment = \"dev\", managed_by = \"terraform\", owner = \"ada\", project = \"shop\"}, got ${jsonencode(output.common_tags)}."
  }
}

run "dev_is_not_production" {
  assert {
    condition     = output.is_production == false
    error_message = "With environment = \"dev\", expected is_production to be the bool false, got ${jsonencode(output.is_production)}."
  }
}

run "prod_is_production" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = output.is_production == true
    error_message = "With environment = \"prod\", expected is_production to be the bool true, got ${jsonencode(output.is_production)}."
  }
}
