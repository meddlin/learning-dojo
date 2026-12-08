# Sensitive values are never put into an error_message: Terraform would refuse to show it.

run "connection_string_is_sensitive" {
  variables {
    db_password = "correct-horse-battery-staple"
  }

  assert {
    condition     = issensitive(output.connection_string)
    error_message = "Expected the connection_string output to be sensitive: it contains the password."
  }
}

run "uses_the_supplied_password" {
  variables {
    db_password = "correct-horse-battery-staple"
  }

  assert {
    condition     = output.connection_string == "postgresql://app:correct-horse-battery-staple@db.internal:5432/orders"
    error_message = "With db_password = \"correct-horse-battery-staple\", expected connection_string to be \"postgresql://app:correct-horse-battery-staple@db.internal:5432/orders\". Yours is sensitive, so it is not shown here; after a Run, terraform output -raw connection_string prints it."
  }

  assert {
    condition     = output.password_source == "supplied"
    error_message = "With db_password set, expected password_source to be \"supplied\", got ${jsonencode(output.password_source)}."
  }
}

run "generates_a_password_when_none_is_supplied" {
  assert {
    condition     = output.password_source == "generated"
    error_message = "Without db_password, expected password_source to be \"generated\", got ${jsonencode(output.password_source)}."
  }

  assert {
    condition     = output.connection_string == "postgresql://app:${random_password.db.result}@db.internal:5432/orders"
    error_message = "Without db_password, expected connection_string to use the password from random_password.db: \"postgresql://app:<generated password>@db.internal:5432/orders\"."
  }
}

run "generated_password_is_24_url_safe_characters" {
  assert {
    condition     = can(regex("^[A-Za-z0-9_.~-]{24}$", random_password.db.result))
    error_message = "Expected random_password.db to make 24 characters from letters, digits and - _ . ~ only (characters such as @, : and / would break the connection string); yours has ${nonsensitive(length(random_password.db.result))} characters (the characters themselves are sensitive, so they are not shown)."
  }
}

run "password_source_is_not_sensitive" {
  assert {
    condition     = !issensitive(output.password_source)
    error_message = "Expected password_source not to be sensitive. Whether a password was supplied reveals nothing about it, so nonsensitive() is justified there (and only there)."
  }
}

run "app_release_hides_only_the_secrets" {
  assert {
    condition     = issensitive(terraform_data.app_release.triggers_replace.database_url)
    error_message = "Expected database_url in terraform_data.app_release's triggers_replace to be sensitive: it contains the password."
  }

  assert {
    condition     = issensitive(terraform_data.app_release.triggers_replace.payments_api_key)
    error_message = "Expected payments_api_key in terraform_data.app_release's triggers_replace to be sensitive. A value read with file() is not sensitive until you wrap it in sensitive()."
  }

  assert {
    condition     = !issensitive(terraform_data.app_release.triggers_replace.log_level)
    error_message = "Expected log_level to stay visible: mark only the secrets sensitive, not the whole object."
  }
}

run "app_release_reads_the_api_key_from_the_file" {
  assert {
    condition     = terraform_data.app_release.triggers_replace.payments_api_key == "pk_test_dojo_8f3a91c2e7b4d605"
    error_message = "Expected payments_api_key to be the contents of payments-api-key.txt without its trailing newline: \"pk_test_dojo_8f3a91c2e7b4d605\"."
  }

  assert {
    condition     = terraform_data.app_release.triggers_replace.log_level == "info"
    error_message = "Expected log_level to be \"info\", got ${jsonencode(terraform_data.app_release.triggers_replace.log_level)}."
  }
}

run "rejects_a_short_password" {
  command = plan

  variables {
    db_password = "hunter2"
  }

  expect_failures = [var.db_password]
}
