# Every run block uses these values unless it sets its own.
variables {
  org         = "Acme"
  project     = "Payments Portal"
  environment = "prod"
  component   = "API"
}

run "builds_a_lowercase_hyphenated_prefix" {
  assert {
    condition     = output.name_prefix == "acme-prod-payments-portal-api"
    error_message = "With org \"Acme\", environment \"prod\", project \"Payments Portal\" and component \"API\", expected name_prefix \"acme-prod-payments-portal-api\", got ${jsonencode(output.name_prefix)}."
  }
}

run "collapses_runs_of_other_characters" {
  variables {
    project   = "Data__Lake  2_"
    component = "Batch -- Jobs"
  }

  assert {
    condition     = output.name_prefix == "acme-prod-data-lake-2-batch-jobs"
    error_message = "Each run of characters other than a-z and 0-9 becomes one hyphen, and none is left at either end: with project \"Data__Lake  2_\" and component \"Batch -- Jobs\", expected \"acme-prod-data-lake-2-batch-jobs\" (32 characters, the default limit), got ${jsonencode(output.name_prefix)}."
  }
}

run "truncates_without_a_trailing_hyphen" {
  variables {
    max_prefix_length = 19
  }

  assert {
    condition     = output.name_prefix == "acme-prod-payments"
    error_message = "With max_prefix_length = 19, the first 19 characters are \"acme-prod-payments-\"; without the trailing hyphen, expected \"acme-prod-payments\", got ${jsonencode(output.name_prefix)}."
  }
}

run "names_each_resource_kind" {
  variables {
    resource_kinds = ["queue", "bucket"]
  }

  assert {
    condition     = jsonencode(output.names) == jsonencode({ bucket = "acme-prod-payments-portal-api-bucket", queue = "acme-prod-payments-portal-api-queue" })
    error_message = "With resource_kinds [\"queue\", \"bucket\"], expected names {bucket = \"acme-prod-payments-portal-api-bucket\", queue = \"acme-prod-payments-portal-api-queue\"}, got ${jsonencode(output.names)}."
  }
}

run "standard_tags_win_over_extra_tags" {
  variables {
    extra_tags = {
      CostCentre  = "cc-1042"
      Environment = "dev"
      ManagedBy   = "console"
    }
  }

  assert {
    condition = jsonencode(output.tags) == jsonencode({
      Component   = "api"
      CostCentre  = "cc-1042"
      Environment = "prod"
      ManagedBy   = "terraform"
      Org         = "acme"
      Project     = "payments-portal"
    })
    error_message = "Extra tags are added, but Environment and ManagedBy keep their standard values (and tag values are normalised): expected {Component = \"api\", CostCentre = \"cc-1042\", Environment = \"prod\", ManagedBy = \"terraform\", Org = \"acme\", Project = \"payments-portal\"}, got ${jsonencode(output.tags)}."
  }
}

run "tags_each_kind_with_its_name" {
  variables {
    resource_kinds = ["bucket"]
    extra_tags = {
      Team = "payments"
    }
  }

  assert {
    condition = jsonencode(output.tags_by_kind) == jsonencode({
      bucket = {
        Component   = "api"
        Environment = "prod"
        ManagedBy   = "terraform"
        Name        = "acme-prod-payments-portal-api-bucket"
        Org         = "acme"
        Project     = "payments-portal"
        Team        = "payments"
      }
    })
    error_message = "Expected tags_by_kind to be {bucket = <the tags, plus Name = \"acme-prod-payments-portal-api-bucket\">}, got ${jsonencode(output.tags_by_kind)}."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "production"
  }

  expect_failures = [var.environment]
}

run "rejects_symbols_in_names" {
  command = plan

  variables {
    org       = "ac me"
    project   = "payments/portal"
    component = "api@v2"
  }

  expect_failures = [var.org, var.project, var.component]
}

run "rejects_reserved_tag_keys_in_any_case" {
  command = plan

  variables {
    extra_tags = {
      "AWS:CreatedBy" = "someone"
    }
  }

  expect_failures = [var.extra_tags]
}
