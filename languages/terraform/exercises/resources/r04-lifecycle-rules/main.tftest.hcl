run "starts_with_the_configured_count" {
  variables {
    desired_count = 2
  }

  assert {
    condition     = output.desired_count == 2
    error_message = "With desired_count = 2, expected the desired_count output to be 2, got ${jsonencode(output.desired_count)}."
  }
}

run "ignores_later_changes_to_the_count" {
  variables {
    desired_count = 5
  }

  assert {
    condition     = output.desired_count == 2
    error_message = "The group was created with 2 and ignores changes to its input, so changing desired_count to 5 should keep 2; got ${jsonencode(output.desired_count)}."
  }
}

run "resizing_updates_the_server_in_place" {
  variables {
    instance_type = "t3.large"
  }

  assert {
    condition     = output.app_server_id != null && output.app_server_id == run.starts_with_the_configured_count.app_server_id
    error_message = "A new instance_type should update app_server in place, so it keeps its id. Before: ${jsonencode(run.starts_with_the_configured_count.app_server_id)}. After: ${jsonencode(output.app_server_id)}."
  }
}

run "new_version_replaces_the_server" {
  variables {
    instance_type = "t3.large"
    app_version   = "1.1.0"
  }

  assert {
    condition     = output.app_server_id != null && output.app_server_id != run.resizing_updates_the_server_in_place.app_server_id
    error_message = "A new app_version changes release, which should replace app_server (a new id). The id stayed ${jsonencode(output.app_server_id)}. (A reference to release's id only fires when the release is replaced; an update in place keeps the id.)"
  }
}

run "new_version_updates_the_release_in_place" {
  variables {
    instance_type = "t3.large"
    app_version   = "1.2.0"
  }

  assert {
    condition     = output.release_id != null && output.release_id == run.starts_with_the_configured_count.release_id
    error_message = "A new app_version should update release in place, so it keeps its id. Before: ${jsonencode(run.starts_with_the_configured_count.release_id)}. After: ${jsonencode(output.release_id)}."
  }

  assert {
    condition     = output.app_server_id != null && output.app_server_id != run.new_version_replaces_the_server.app_server_id
    error_message = "Every new app_version should replace app_server again; the id stayed ${jsonencode(output.app_server_id)}."
  }
}
