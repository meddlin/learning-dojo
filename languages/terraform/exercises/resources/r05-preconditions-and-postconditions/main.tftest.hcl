run "dev_cluster_with_one_replica_is_fine" {
  assert {
    condition     = output.endpoint == "https://shop-dev-lb.example.com"
    error_message = "With the defaults, expected endpoint to be \"https://shop-dev-lb.example.com\", got ${jsonencode(output.endpoint)}."
  }
}

run "prod_needs_at_least_two_replicas" {
  command = plan

  variables {
    environment = "prod"
    zones       = ["eu-west-1a", "eu-west-1b"]
    replicas    = 1
  }

  expect_failures = [terraform_data.cluster]
}

run "prod_needs_at_least_two_zones" {
  command = plan

  variables {
    environment = "prod"
    zones       = ["eu-west-1a"]
    replicas    = 3
  }

  expect_failures = [terraform_data.cluster]
}

run "prod_with_enough_replicas_and_zones_is_accepted" {
  variables {
    environment = "prod"
    zones       = ["eu-west-1a", "eu-west-1b"]
    replicas    = 3
  }

  assert {
    condition     = output.endpoint == "https://shop-prod-lb.example.com"
    error_message = "With 3 replicas in 2 zones, a prod cluster is fine; expected endpoint to be \"https://shop-prod-lb.example.com\", got ${jsonencode(output.endpoint)}."
  }
}

run "long_load_balancer_names_break_the_postcondition" {
  variables {
    name = "customer-notifications-service"
  }

  expect_failures = [terraform_data.load_balancer]
}

run "no_endpoint_without_replicas" {
  command = plan

  variables {
    replicas = 0
  }

  expect_failures = [output.endpoint]
}

run "negative_replicas_fail_validation" {
  command = plan

  variables {
    replicas = -1
  }

  expect_failures = [var.replicas]
}

run "fractional_replicas_fail_validation" {
  command = plan

  variables {
    replicas = 1.5
  }

  expect_failures = [var.replicas]
}
