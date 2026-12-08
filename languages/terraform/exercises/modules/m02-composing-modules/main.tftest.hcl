run "network_has_one_subnet_per_zone" {
  variables {
    zones = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
  }

  assert {
    condition     = try(length(output.subnet_ids) == 3 && length(distinct(output.subnet_ids)) == 3, false)
    error_message = "With three zones, expected subnet_ids to hold three different subnet ids, got ${jsonencode(output.subnet_ids)}."
  }
}

run "database_is_named_after_the_stack" {
  variables {
    name = "books"
  }

  assert {
    condition     = can(regex("^books-db\\.[0-9a-f]{8}\\.db\\.internal:5432$", output.database_endpoint))
    error_message = "With name = \"books\", expected database_endpoint to be the database module's endpoint for \"books-db\" (such as \"books-db.1f0c79ad.db.internal:5432\"), got ${jsonencode(output.database_endpoint)}."
  }
}

run "database_sits_in_the_network_subnets" {
  variables {
    zones = ["eu-west-1a", "eu-west-1b"]
  }

  assert {
    condition     = try(length(output.subnet_ids) == 2 && jsonencode(output.database_subnet_ids) == jsonencode(output.subnet_ids), false)
    error_message = "Expected database_subnet_ids to equal subnet_ids (the network's two subnets). subnet_ids is ${jsonencode(output.subnet_ids)}, database_subnet_ids is ${jsonencode(output.database_subnet_ids)}."
  }
}

run "app_runs_in_the_network" {
  variables {
    zones = ["eu-west-1a", "eu-west-1b"]
  }

  assert {
    condition     = try(output.network_id != null && output.app_settings.network_id == output.network_id, false)
    error_message = "Expected app_settings.network_id to equal network_id (the network's id). network_id is ${jsonencode(output.network_id)}, app_settings.network_id is ${jsonencode(try(output.app_settings.network_id, null))}."
  }

  assert {
    condition     = try(length(output.subnet_ids) == 2 && jsonencode(output.app_settings.subnet_ids) == jsonencode(output.subnet_ids), false)
    error_message = "Expected app_settings.subnet_ids to equal subnet_ids (the network's two subnets). subnet_ids is ${jsonencode(output.subnet_ids)}, app_settings.subnet_ids is ${jsonencode(try(output.app_settings.subnet_ids, null))}."
  }
}

run "app_connects_to_the_database" {
  assert {
    condition     = try(output.database_endpoint != null && output.app_settings.database_endpoint == output.database_endpoint, false)
    error_message = "Expected app_settings.database_endpoint to equal database_endpoint (the database's endpoint). database_endpoint is ${jsonencode(output.database_endpoint)}, app_settings.database_endpoint is ${jsonencode(try(output.app_settings.database_endpoint, null))}."
  }
}

run "app_url_uses_the_stack_name" {
  variables {
    name = "books"
  }

  assert {
    condition     = output.app_url == "https://books.internal"
    error_message = "With name = \"books\", expected app_url to be \"https://books.internal\", got ${jsonencode(output.app_url)}."
  }
}
