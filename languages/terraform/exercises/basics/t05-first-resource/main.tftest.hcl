# State carries over from one run block to the next, like repeated applies in one folder.

run "plan_knows_the_input_before_apply" {
  command = plan

  assert {
    condition     = jsonencode(terraform_data.release.input) == jsonencode({ app = "web", version = "1.0.0" })
    error_message = "With the defaults, expected terraform_data.release to plan input = {app = \"web\", version = \"1.0.0\"}, got ${jsonencode(terraform_data.release.input)}."
  }
}

run "apply_creates_the_release" {
  assert {
    condition     = output.release_id != null && output.release_id == terraform_data.release.id
    error_message = "Expected release_id to be the id attribute of terraform_data.release (${jsonencode(terraform_data.release.id)}), got ${jsonencode(output.release_id)}."
  }
}

run "label_reads_the_output_attribute" {
  assert {
    condition     = output.release_label == "web@1.0.0"
    error_message = "With the defaults, expected release_label to be \"web@1.0.0\", got ${jsonencode(output.release_label)}."
  }
}

run "applying_again_keeps_the_same_id" {
  assert {
    condition     = output.release_id != null && output.release_id == run.apply_creates_the_release.release_id
    error_message = "Applying the same configuration again should change nothing, so release_id should still be ${jsonencode(run.apply_creates_the_release.release_id)}; got ${jsonencode(output.release_id)}."
  }
}

run "follows_the_variables" {
  variables {
    app_name    = "api"
    app_version = "2.3.1"
  }

  assert {
    condition     = jsonencode(terraform_data.release.input) == jsonencode({ app = "api", version = "2.3.1" })
    error_message = "With app_name = \"api\" and app_version = \"2.3.1\", expected input = {app = \"api\", version = \"2.3.1\"}, got ${jsonencode(terraform_data.release.input)}."
  }

  assert {
    condition     = output.release_label == "api@2.3.1"
    error_message = "With app_name = \"api\" and app_version = \"2.3.1\", expected release_label to be \"api@2.3.1\", got ${jsonencode(output.release_label)}."
  }
}
