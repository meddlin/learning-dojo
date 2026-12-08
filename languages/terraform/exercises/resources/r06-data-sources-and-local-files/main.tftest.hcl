run "reads_the_app_name" {
  assert {
    condition     = output.app_name == "shop"
    error_message = "config/app.json says the name is \"shop\"; got ${jsonencode(output.app_name)}."
  }
}

run "port_is_a_number" {
  assert {
    condition     = output.port == 8080
    error_message = "Expected port to be the number 8080, got ${jsonencode(output.port)}."
  }
}

run "features_keep_their_order" {
  assert {
    condition     = jsonencode(output.features) == jsonencode(["search", "checkout", "reviews"])
    error_message = "Expected features to be [\"search\", \"checkout\", \"reviews\"], got ${jsonencode(output.features)}."
  }
}

run "reports_the_checksum_from_the_data_source" {
  assert {
    condition     = output.config_sha256 == filesha256("${path.module}/config/app.json")
    error_message = "Expected config_sha256 to be the SHA-256 of config/app.json, ${filesha256("${path.module}/config/app.json")}; got ${jsonencode(output.config_sha256)}."
  }
}

run "reads_the_file_that_config_file_names" {
  variables {
    config_file = "staging.json"
  }

  assert {
    condition     = output.app_name == "shop-staging" && output.port == 9090
    error_message = "With config_file = \"staging.json\", expected app_name \"shop-staging\" and port 9090, got ${jsonencode(output.app_name)} and ${jsonencode(output.port)}."
  }
}

run "writes_the_env_file_under_generated" {
  assert {
    condition     = try(endswith("/${output.env_file}", "/generated/shop.env") && fileexists(output.env_file), false)
    error_message = "Expected env_file to be \"<path.module>/generated/shop.env\", and the file to exist after apply; got ${jsonencode(output.env_file)}."
  }
}

run "env_file_has_one_line_per_setting" {
  assert {
    condition     = try(file(output.env_file), null) == "APP_NAME=shop\nAPP_VERSION=2.4.1\nAPP_PORT=8080\nAPP_FEATURES=search,checkout,reviews\n"
    error_message = "Expected the env file to contain \"APP_NAME=shop\\nAPP_VERSION=2.4.1\\nAPP_PORT=8080\\nAPP_FEATURES=search,checkout,reviews\\n\" (a newline after every line), got ${jsonencode(try(file(output.env_file), null))}."
  }
}

run "env_file_follows_the_config" {
  variables {
    config_file = "staging.json"
  }

  assert {
    condition     = try(endswith("/${output.env_file}", "/generated/shop-staging.env") && file(output.env_file) == "APP_NAME=shop-staging\nAPP_VERSION=2.5.0-rc.1\nAPP_PORT=9090\nAPP_FEATURES=search\n", false)
    error_message = "With config_file = \"staging.json\", expected generated/shop-staging.env to contain \"APP_NAME=shop-staging\\nAPP_VERSION=2.5.0-rc.1\\nAPP_PORT=9090\\nAPP_FEATURES=search\\n\"; got the path ${jsonencode(output.env_file)} with the content ${jsonencode(try(file(output.env_file), null))}."
  }

  assert {
    condition     = !fileexists("${path.module}/generated/shop.env")
    error_message = "The env file is a managed resource: when its name changes, Terraform replaces it, so generated/shop.env should be gone."
  }
}
