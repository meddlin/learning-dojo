# In terraform test a failed check fails the run, unless the run lists it in expect_failures.
# health/shop.json reports "ok" and version 1.4.2; health/search.json reports "degraded";
# there is no health/billing.json.

run "healthy_service_passes_every_check" {
  assert {
    condition     = terraform_data.service.output.name == "shop"
    error_message = "Expected the shop service to be deployed, got ${jsonencode(terraform_data.service.output.name)}."
  }
}

run "warns_when_the_service_is_degraded" {
  variables {
    service_name = "search"
  }

  expect_failures = [check.service_health]
}

run "warns_when_the_running_version_differs" {
  variables {
    app_version = "1.5.0"
  }

  expect_failures = [check.service_health]
}

run "warns_when_the_health_report_is_missing" {
  variables {
    service_name = "billing"
  }

  expect_failures = [check.service_health]
}

run "failed_checks_do_not_block_apply" {
  variables {
    service_name = "search"
    app_version  = "1.5.0"
  }

  expect_failures = [check.service_health]

  assert {
    condition     = terraform_data.service.output.name == "search" && terraform_data.service.output.version == "1.5.0"
    error_message = "A failed check is only a warning, so the apply should still deploy search 1.5.0; got ${jsonencode(terraform_data.service.output)}."
  }
}

run "warns_about_a_single_replica_in_prod" {
  variables {
    environment = "prod"
    replicas    = 1
  }

  expect_failures = [check.prod_redundancy]
}

run "allows_two_replicas_in_prod" {
  variables {
    environment = "prod"
    replicas    = 2
  }

  assert {
    condition     = terraform_data.service.output.replicas == 2
    error_message = "Expected prod to run with 2 replicas, got ${jsonencode(terraform_data.service.output.replicas)}."
  }
}

run "allows_a_single_replica_outside_prod" {
  variables {
    environment = "dev"
    replicas    = 1
  }

  assert {
    condition     = terraform_data.service.output.replicas == 1
    error_message = "Expected dev to run with 1 replica, got ${jsonencode(terraform_data.service.output.replicas)}."
  }
}
