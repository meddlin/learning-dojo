variables {
  environment = "dev"
  image_id    = "ami-1111aaaa"
  zones       = ["eu-west-1a", "eu-west-1b", "eu-west-1c"]
}

run "server_name_starts_with_the_environment" {
  assert {
    condition     = can(regex("^dev-[a-z]+-[a-z]+$", output.server_name))
    error_message = "With environment = \"dev\", expected server_name to look like \"dev-<adjective>-<animal>\", got ${jsonencode(output.server_name)}."
  }
}

run "port_is_between_8000_and_8999" {
  assert {
    condition     = try(output.port >= 8000 && output.port <= 8999, false)
    error_message = "Expected port to be a number from 8000 to 8999, got ${jsonencode(output.port)}."
  }
}

run "chooses_two_different_zones_from_the_list" {
  assert {
    condition     = try(length(output.chosen_zones) == 2 && length(distinct(output.chosen_zones)) == 2 && alltrue([for z in output.chosen_zones : contains(["eu-west-1a", "eu-west-1b", "eu-west-1c"], z)]), false)
    error_message = "Expected chosen_zones to hold 2 different zones out of [\"eu-west-1a\", \"eu-west-1b\", \"eu-west-1c\"], got ${jsonencode(output.chosen_zones)}."
  }
}

run "same_keepers_keep_the_values" {
  assert {
    condition     = output.server_name != null && output.server_name == run.server_name_starts_with_the_environment.server_name
    error_message = "Nothing changed, so server_name should stay the same. Before: ${jsonencode(run.server_name_starts_with_the_environment.server_name)}. After: ${jsonencode(output.server_name)}."
  }

  assert {
    condition     = output.port != null && output.port == run.server_name_starts_with_the_environment.port
    error_message = "Nothing changed, so port should stay the same. Before: ${jsonencode(run.server_name_starts_with_the_environment.port)}. After: ${jsonencode(output.port)}."
  }
}

run "new_image_draws_a_new_name" {
  variables {
    image_id = "ami-2222bbbb"
  }

  assert {
    condition     = can(regex("^dev-[a-z]+-[a-z]+$", output.server_name)) && output.server_name != run.server_name_starts_with_the_environment.server_name
    error_message = "image_id is a keeper of the server name, so a new image should draw a new \"dev-...\" name. Before: ${jsonencode(run.server_name_starts_with_the_environment.server_name)}. After: ${jsonencode(output.server_name)}."
  }
}

run "port_does_not_depend_on_the_image" {
  variables {
    image_id = "ami-2222bbbb"
  }

  assert {
    condition     = output.port != null && output.port == run.server_name_starts_with_the_environment.port
    error_message = "The port has no keepers, so a new image should leave it unchanged. Before: ${jsonencode(run.server_name_starts_with_the_environment.port)}. After: ${jsonencode(output.port)}."
  }
}

run "new_environment_renames_the_server" {
  variables {
    environment = "prod"
    image_id    = "ami-2222bbbb"
  }

  assert {
    condition     = can(regex("^prod-[a-z]+-[a-z]+$", output.server_name))
    error_message = "With environment = \"prod\", expected server_name to look like \"prod-<adjective>-<animal>\", got ${jsonencode(output.server_name)}."
  }
}
