# team has no default, so every run block has to supply it.

run "greets_the_world_by_default" {
  variables {
    team = "platform"
  }

  assert {
    condition     = output.greeting == "Hello, world!"
    error_message = "With the default name, expected \"Hello, world!\", got ${jsonencode(output.greeting)}."
  }
}

run "greets_whoever_is_named" {
  variables {
    name = "Ada"
    team = "data"
  }

  assert {
    condition     = output.greeting == "Hello, Ada!"
    error_message = "With name = \"Ada\", expected \"Hello, Ada!\", got ${jsonencode(output.greeting)}."
  }
}

run "says_which_team" {
  variables {
    name = "Ada"
    team = "data"
  }

  assert {
    condition     = output.team_greeting == "Ada is on the data team."
    error_message = "Expected \"Ada is on the data team.\", got ${jsonencode(output.team_greeting)}."
  }
}

run "url_uses_the_default_port" {
  variables {
    team = "platform"
  }

  assert {
    condition     = output.url == "http://world.internal:8080"
    error_message = "With the defaults, expected \"http://world.internal:8080\", got ${jsonencode(output.url)}."
  }
}

run "url_uses_name_and_port" {
  variables {
    name = "api"
    team = "platform"
    port = 9000
  }

  assert {
    condition     = output.url == "http://api.internal:9000"
    error_message = "With name = \"api\" and port = 9000, expected \"http://api.internal:9000\", got ${jsonencode(output.url)}."
  }
}

run "port_accepts_a_numeric_string" {
  variables {
    name = "api"
    team = "platform"
    port = "443"
  }

  assert {
    condition     = output.url == "http://api.internal:443"
    error_message = "A number variable converts \"443\" to 443; expected \"http://api.internal:443\", got ${jsonencode(output.url)}."
  }
}
