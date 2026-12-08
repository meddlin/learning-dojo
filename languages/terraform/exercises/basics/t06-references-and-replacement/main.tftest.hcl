# Each run block applies on top of the state the one before it left, like editing and
# applying again. The later ones change one variable and compare ids with earlier runs.

run "creates_the_network" {
  assert {
    condition     = try(terraform_data.network.output.cidr, null) == "10.0.0.0/16"
    error_message = "Expected terraform_data.network to have input = {cidr = \"10.0.0.0/16\"}, got ${jsonencode(terraform_data.network.output)}."
  }

  assert {
    condition     = output.network_id != null && output.network_id == terraform_data.network.id
    error_message = "Expected network_id to be the id of terraform_data.network (${jsonencode(terraform_data.network.id)}), got ${jsonencode(output.network_id)}."
  }
}

run "creates_the_server_in_the_network" {
  assert {
    condition     = try(terraform_data.server.output.network_id, null) == terraform_data.network.id
    error_message = "Expected the server's input.network_id to be the network's id, ${jsonencode(terraform_data.network.id)}; the server's input is ${jsonencode(terraform_data.server.output)}."
  }

  assert {
    condition     = try(terraform_data.server.output.name, null) == "web-1"
    error_message = "Expected the server's input.name to be \"web-1\"; the server's input is ${jsonencode(terraform_data.server.output)}."
  }

  assert {
    condition     = output.server_id != null && output.server_id == terraform_data.server.id
    error_message = "Expected server_id to be the id of terraform_data.server (${jsonencode(terraform_data.server.id)}), got ${jsonencode(output.server_id)}."
  }
}

run "renaming_the_server_updates_it_in_place" {
  variables {
    server_name = "web-2"
  }

  assert {
    condition     = try(terraform_data.server.output.name, null) == "web-2"
    error_message = "With server_name = \"web-2\", expected the server's input.name to be \"web-2\"; the server's input is ${jsonencode(terraform_data.server.output)}."
  }

  assert {
    condition     = output.server_id != null && output.server_id == run.creates_the_server_in_the_network.server_id
    error_message = "A new name should update the server in place (~) and keep its id, ${jsonencode(run.creates_the_server_in_the_network.server_id)}; it now has ${jsonencode(output.server_id)}, so it was replaced."
  }
}

run "a_new_image_replaces_the_server" {
  variables {
    server_name   = "web-2"
    image_version = "v2"
  }

  assert {
    condition     = output.server_id != null && output.server_id != run.renaming_the_server_updates_it_in_place.server_id
    error_message = "A new image_version should replace the server (-/+) and give it a new id, but it still has ${jsonencode(output.server_id)}."
  }

  assert {
    condition     = try(terraform_data.server.output.network_id, null) == terraform_data.network.id
    error_message = "The new server should still be in the network, ${jsonencode(terraform_data.network.id)}; its input is ${jsonencode(terraform_data.server.output)}."
  }
}

run "a_new_cidr_updates_only_the_network" {
  variables {
    server_name   = "web-2"
    image_version = "v2"
    network_cidr  = "10.1.0.0/16"
  }

  assert {
    condition     = try(terraform_data.network.output.cidr, null) == "10.1.0.0/16"
    error_message = "With network_cidr = \"10.1.0.0/16\", expected the network's input.cidr to be \"10.1.0.0/16\"; its input is ${jsonencode(terraform_data.network.output)}."
  }

  assert {
    condition     = output.network_id != null && output.network_id == run.creates_the_network.network_id
    error_message = "A new CIDR should update the network in place (~) and keep its id, ${jsonencode(run.creates_the_network.network_id)}; it now has ${jsonencode(output.network_id)}, so it was replaced."
  }

  assert {
    condition     = output.server_id != null && output.server_id == run.a_new_image_replaces_the_server.server_id
    error_message = "The server uses only the network's id, which should not change, so the server should keep its id, ${jsonencode(run.a_new_image_replaces_the_server.server_id)}; it now has ${jsonencode(output.server_id)}."
  }
}
