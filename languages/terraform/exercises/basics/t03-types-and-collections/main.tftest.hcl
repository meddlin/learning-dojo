run "reads_the_first_port" {
  assert {
    condition     = output.first_port == 80
    error_message = "With the default ports, expected first_port to be 80, got ${jsonencode(output.first_port)}."
  }
}

run "converts_numeric_strings_to_numbers" {
  variables {
    ports = ["8080", "8443", "9090"]
  }

  assert {
    condition     = output.first_port == 8080
    error_message = "ports is a list(number), so \"8080\" becomes the number 8080; got ${jsonencode(output.first_port)}."
  }

  assert {
    condition     = output.port_count == 3
    error_message = "Expected port_count to be 3, got ${jsonencode(output.port_count)}."
  }
}

run "reads_a_tag_by_key" {
  variables {
    tags = {
      env  = "prod"
      team = "data"
    }
  }

  assert {
    condition     = output.env == "prod"
    error_message = "Expected env to be \"prod\", got ${jsonencode(output.env)}."
  }
}

run "zones_are_a_set" {
  variables {
    zones = ["eu-west-1b", "eu-west-1a", "eu-west-1b"]
  }

  assert {
    condition     = jsonencode(output.zone_list) == jsonencode(["eu-west-1a", "eu-west-1b"])
    error_message = "A set drops the repeated zone and lists strings in order; expected [\"eu-west-1a\", \"eu-west-1b\"], got ${jsonencode(output.zone_list)}."
  }
}

run "labels_the_default_server" {
  assert {
    condition     = output.server_label == "web-1 (2 CPUs)"
    error_message = "Expected \"web-1 (2 CPUs)\", got ${jsonencode(output.server_label)}."
  }

  assert {
    condition     = output.is_public == false
    error_message = "The default server is not public; got ${jsonencode(output.is_public)}."
  }
}

run "labels_another_server" {
  variables {
    server = {
      name   = "db-1"
      cpus   = 8
      public = "true"
    }
  }

  assert {
    condition     = output.server_label == "db-1 (8 CPUs)"
    error_message = "Expected \"db-1 (8 CPUs)\", got ${jsonencode(output.server_label)}."
  }

  assert {
    condition     = output.is_public == true
    error_message = "public is a bool, so \"true\" becomes true; got ${jsonencode(output.is_public)}."
  }
}
