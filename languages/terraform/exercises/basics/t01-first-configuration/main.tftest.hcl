run "greeting_says_hello_terraform" {
  assert {
    condition     = output.greeting == "Hello, Terraform!"
    error_message = "Expected greeting to be \"Hello, Terraform!\", got ${jsonencode(output.greeting)}."
  }
}

run "answer_is_the_number_42" {
  assert {
    condition     = output.answer == 42
    error_message = "Expected answer to be the number 42, got ${jsonencode(output.answer)}. (A string \"42\" is not equal to the number 42.)"
  }
}

run "ready_is_true" {
  assert {
    condition     = output.ready == true
    error_message = "Expected ready to be the bool true, got ${jsonencode(output.ready)}."
  }
}

run "languages_lists_hcl_then_json" {
  assert {
    condition     = jsonencode(output.languages) == jsonencode(["hcl", "json"])
    error_message = "Expected languages to be [\"hcl\", \"json\"], got ${jsonencode(output.languages)}."
  }
}

run "owner_is_ada_from_platform" {
  assert {
    condition     = jsonencode(output.owner) == jsonencode({ name = "Ada", team = "platform" })
    error_message = "Expected owner to be {name = \"Ada\", team = \"platform\"}, got ${jsonencode(output.owner)}."
  }
}
