# The first run block applies the old layout in before/. The others apply your
# main.tf to the same state (the same state_key), and compare ids with the ones
# the old layout recorded. Without a moved block, Terraform destroys the old
# object and creates a new one, with a new id.

run "applies_the_old_layout" {
  state_key = "platform"

  module {
    source = "./before"
  }

  assert {
    condition     = length(output.server_ids) == 2
    error_message = "The old layout in before/ should create two servers, got ${jsonencode(output.server_ids)}."
  }
}

run "log_bucket_keeps_its_id" {
  state_key = "platform"

  assert {
    condition     = output.log_bucket_id == run.applies_the_old_layout.bucket_id
    error_message = "Expected terraform_data.log_bucket to keep the id of the old terraform_data.bucket, ${jsonencode(run.applies_the_old_layout.bucket_id)}, got ${jsonencode(output.log_bucket_id)}: the old bucket was destroyed and a new one created. A moved block from the old address to the new one prevents that."
  }
}

run "api_server_keeps_its_id" {
  state_key = "platform"

  assert {
    condition     = try(output.server_ids["api"] == run.applies_the_old_layout.server_ids[0], false)
    error_message = "Expected terraform_data.server[\"api\"] to keep the id of the old terraform_data.server[0], ${jsonencode(run.applies_the_old_layout.server_ids[0])}, got ${jsonencode(try(output.server_ids["api"], null))}. Old ids by index: ${jsonencode(run.applies_the_old_layout.server_ids)}; new ids by name: ${jsonencode(output.server_ids)}."
  }
}

run "web_server_keeps_its_id" {
  state_key = "platform"

  assert {
    condition     = try(output.server_ids["web"] == run.applies_the_old_layout.server_ids[1], false)
    error_message = "Expected terraform_data.server[\"web\"] to keep the id of the old terraform_data.server[1], ${jsonencode(run.applies_the_old_layout.server_ids[1])}, got ${jsonencode(try(output.server_ids["web"], null))}. Old ids by index: ${jsonencode(run.applies_the_old_layout.server_ids)}; new ids by name: ${jsonencode(output.server_ids)}."
  }
}

run "database_keeps_its_id_inside_the_module" {
  state_key = "platform"

  assert {
    condition     = output.database_id == run.applies_the_old_layout.database_id
    error_message = "Expected module.database.terraform_data.this to keep the id of the old terraform_data.database, ${jsonencode(run.applies_the_old_layout.database_id)}, got ${jsonencode(output.database_id)}: the old database was destroyed and a new one created. A moved block can point into a module."
  }
}
