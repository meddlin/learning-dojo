# Most run blocks test the module directly, setting its variables. The last one
# runs examples/basic, which calls the module the way another configuration would.

run "names_servers_after_name_and_environment" {
  variables {
    name        = "api"
    environment = "prod"
    server = {
      instances = 3
    }
  }

  assert {
    condition     = jsonencode(output.names) == jsonencode(["api-prod-1", "api-prod-2", "api-prod-3"])
    error_message = "With name = \"api\", environment = \"prod\" and 3 instances, expected names to be [\"api-prod-1\", \"api-prod-2\", \"api-prod-3\"], got ${jsonencode(output.names)}."
  }

  assert {
    condition     = try(jsonencode(sort(keys(output.servers))) == jsonencode(["api-prod-1", "api-prod-2", "api-prod-3"]), false)
    error_message = "Expected servers to have one entry per server, keyed by name (api-prod-1 to api-prod-3), got ${jsonencode(output.servers)}."
  }

  assert {
    condition     = try(length(distinct([for s in values(output.servers) : s.id])) == 3 && alltrue([for s in values(output.servers) : can(regex("^[0-9a-f]{8}-", s.id))]), false)
    error_message = "Expected each entry of servers to hold the id of its own terraform_data.server instance (a generated id such as \"1f0c79ad-...\"), got ${jsonencode(output.servers)}."
  }
}

run "uses_the_size_and_visibility_the_caller_sets" {
  variables {
    name        = "api"
    environment = "prod"
    server = {
      size      = "medium"
      instances = 2
      public    = true
    }
  }

  assert {
    condition     = output.instance_type == "t3.medium"
    error_message = "With size = \"medium\", expected instance_type to be \"t3.medium\", got ${jsonencode(output.instance_type)}."
  }

  assert {
    condition     = try(length(output.servers) == 2 && alltrue([for s in values(output.servers) : s.instance_type == "t3.medium" && s.public == true]), false)
    error_message = "Expected servers to hold 2 servers, each with instance_type = \"t3.medium\" and public = true, got ${jsonencode(output.servers)}."
  }
}

run "fills_in_attributes_the_caller_leaves_out" {
  variables {
    name        = "api"
    environment = "staging"
    server = {
      instances = 2
    }
  }

  assert {
    condition     = output.instance_type == "t3.small"
    error_message = "server sets only instances, so size should default to \"small\" and instance_type be \"t3.small\"; got ${jsonencode(output.instance_type)}."
  }

  assert {
    condition     = try(length(output.servers) == 2 && alltrue([for s in values(output.servers) : s.public == false]), false)
    error_message = "server sets only instances = 2, so expected 2 servers with public = false (the default), got ${jsonencode(output.servers)}."
  }
}

run "adds_the_standard_tags" {
  variables {
    name        = "api"
    environment = "prod"
    tags = {
      team = "payments"
    }
  }

  assert {
    condition     = jsonencode(output.tags) == jsonencode({ environment = "prod", managed_by = "terraform", name = "api", team = "payments" })
    error_message = "With name = \"api\", environment = \"prod\" and tags = {team = \"payments\"}, expected tags to be {environment = \"prod\", managed_by = \"terraform\", name = \"api\", team = \"payments\"}, got ${jsonencode(output.tags)}."
  }
}

run "rejects_an_unknown_environment" {
  command = plan

  variables {
    name        = "api"
    environment = "production"
  }

  expect_failures = [var.environment]
}

run "rejects_a_badly_formed_name" {
  command = plan

  variables {
    name        = "web_server"
    environment = "dev"
  }

  expect_failures = [var.name]
}

run "rejects_an_unknown_size" {
  command = plan

  variables {
    name        = "api"
    environment = "dev"
    server = {
      size = "huge"
    }
  }

  expect_failures = [var.server]
}

run "basic_example_works_with_only_the_required_inputs" {
  module {
    source = "./examples/basic"
  }

  assert {
    condition     = jsonencode(output.names) == jsonencode(["web-dev-1"])
    error_message = "examples/basic sets only name = \"web\" and environment = \"dev\", so expected one server named [\"web-dev-1\"], got ${jsonencode(output.names)}."
  }

  assert {
    condition     = output.instance_type == "t3.small"
    error_message = "examples/basic leaves server out, so expected the default size and instance_type \"t3.small\", got ${jsonencode(output.instance_type)}."
  }
}
