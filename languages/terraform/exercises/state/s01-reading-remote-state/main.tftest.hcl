# The state files come from files/state/: dev has two private subnets, prod has three,
# and only prod's state has the flow_logs_bucket output.

run "reads_the_dev_vpc_id_by_default" {
  assert {
    condition     = output.vpc_id == "vpc-0d3f5a1b2c4e6a7b8"
    error_message = "With the default environment (dev), expected vpc_id \"vpc-0d3f5a1b2c4e6a7b8\" from state/network-dev.tfstate, got ${jsonencode(output.vpc_id)}."
  }
}

run "reads_the_prod_state_for_prod" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = output.vpc_id == "vpc-0f9e8d7c6b5a49382"
    error_message = "With environment = \"prod\", expected vpc_id \"vpc-0f9e8d7c6b5a49382\" from state/network-prod.tfstate, got ${jsonencode(output.vpc_id)}."
  }
}

run "lists_app_subnet_ids_in_zone_order" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = jsonencode(output.app_subnet_ids) == jsonencode(["subnet-0c4d5e6f708192a3b", "subnet-0d5e6f708192a3b4c", "subnet-0e6f708192a3b4c5d"])
    error_message = "With environment = \"prod\", expected app_subnet_ids to be the ids of eu-west-1a, eu-west-1b and eu-west-1c: [\"subnet-0c4d5e6f708192a3b\", \"subnet-0d5e6f708192a3b4c\", \"subnet-0e6f708192a3b4c5d\"], got ${jsonencode(output.app_subnet_ids)}."
  }
}

run "lists_the_private_subnet_cidrs" {
  variables {
    environment = "dev"
  }

  assert {
    condition     = jsonencode(output.db_ingress_cidrs) == jsonencode(["10.10.1.0/24", "10.10.2.0/24"])
    error_message = "With environment = \"dev\", expected db_ingress_cidrs to be [\"10.10.1.0/24\", \"10.10.2.0/24\"], got ${jsonencode(output.db_ingress_cidrs)}."
  }
}

run "places_an_app_server_in_each_private_subnet" {
  variables {
    environment = "prod"
  }

  assert {
    condition = jsonencode({ for zone, server in terraform_data.app_server : zone => server.output }) == jsonencode({
      "eu-west-1a" = { subnet_id = "subnet-0c4d5e6f708192a3b", vpc_id = "vpc-0f9e8d7c6b5a49382" }
      "eu-west-1b" = { subnet_id = "subnet-0d5e6f708192a3b4c", vpc_id = "vpc-0f9e8d7c6b5a49382" }
      "eu-west-1c" = { subnet_id = "subnet-0e6f708192a3b4c5d", vpc_id = "vpc-0f9e8d7c6b5a49382" }
    })
    error_message = "With environment = \"prod\", expected terraform_data.app_server to have one instance per zone (\"eu-west-1a\", \"eu-west-1b\", \"eu-west-1c\"), each with input = { vpc_id, subnet_id }; got ${jsonencode({ for zone, server in terraform_data.app_server : zone => server.output })}."
  }
}

run "reads_the_flow_logs_bucket_from_prod" {
  variables {
    environment = "prod"
  }

  assert {
    condition     = output.flow_logs_bucket == "acme-prod-vpc-flow-logs"
    error_message = "With environment = \"prod\", expected flow_logs_bucket \"acme-prod-vpc-flow-logs\", got ${jsonencode(output.flow_logs_bucket)}."
  }
}

run "flow_logs_bucket_is_null_when_the_state_lacks_it" {
  variables {
    environment = "dev"
  }

  assert {
    condition     = output.flow_logs_bucket == null
    error_message = "Dev's state has no flow_logs_bucket output, so expected null, got ${jsonencode(output.flow_logs_bucket)}."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    environment = "staging"
  }

  expect_failures = [var.environment]
}
