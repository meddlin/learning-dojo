run "names_the_logs_bucket_for_the_default_environment" {
  assert {
    condition     = output.logs_bucket == "acme-dev-logs"
    error_message = "With the default environment, expected logs_bucket to be \"acme-dev-logs\", got ${jsonencode(output.logs_bucket)}."
  }
}

run "passes_the_environment_to_both_buckets" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = output.logs_bucket == "acme-prod-logs"
    error_message = "With environment = \"prod\", expected logs_bucket to be \"acme-prod-logs\", got ${jsonencode(output.logs_bucket)}."
  }

  assert {
    condition     = output.assets_arn == "arn:aws:s3:::acme-prod-assets"
    error_message = "With environment = \"prod\", expected assets_arn to be \"arn:aws:s3:::acme-prod-assets\", got ${jsonencode(output.assets_arn)}."
  }
}

run "turns_versioning_off_only_for_assets" {
  variables {
    environment = "dev"
  }

  assert {
    condition     = jsonencode(output.versioning) == jsonencode({ assets = false, logs = true })
    error_message = "Expected versioning to be {assets = false, logs = true} (the logs call keeps the module's default), got ${jsonencode(output.versioning)}."
  }
}

run "tags_the_assets_bucket_for_the_web_team" {
  variables {
    environment = "staging"
  }

  assert {
    condition     = jsonencode(output.assets_tags) == jsonencode({ environment = "staging", managed_by = "terraform", team = "web" })
    error_message = "With environment = \"staging\", expected assets_tags to be {environment = \"staging\", managed_by = \"terraform\", team = \"web\"}, got ${jsonencode(output.assets_tags)}."
  }
}

run "each_module_call_creates_its_own_bucket" {
  variables {
    environment = "dev"
  }

  assert {
    condition     = try(jsonencode(sort(keys(output.bucket_ids))) == jsonencode(["assets", "logs"]), false)
    error_message = "Expected bucket_ids to have the keys assets and logs, got ${jsonencode(output.bucket_ids)}."
  }

  assert {
    condition     = try(alltrue([for id in values(output.bucket_ids) : can(regex("^[0-9a-f]{8}-", id))]), false)
    error_message = "Expected bucket_ids to hold each module's id output (a generated id such as \"fdc7eb61-7f36-...\"), got ${jsonencode(output.bucket_ids)}."
  }

  assert {
    condition     = try(output.bucket_ids["logs"] != output.bucket_ids["assets"], false)
    error_message = "Each module call creates its own bucket, so the two ids differ; got ${jsonencode(output.bucket_ids)}."
  }
}
